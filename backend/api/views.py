from django.db import connection, transaction
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.parsers import JSONParser, MultiPartParser, FormParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import CustomUser, Product, Order, OrderItem, UserSession
from .permissions import IsPharmacistOrReadOnly
from .serializers import (
    LoginSerializer,
    OrderCreateSerializer,
    OrderSerializer,
    ProductSerializer,
    ProfileUpdateSerializer,
    RegisterSerializer,
    UserSerializer,
    UserSessionSerializer,
)

# Exercise 08: Server-enforced search row limit
MAX_SEARCH_ROW_LIMIT = 20


def _first_serializer_error(errors):
    if isinstance(errors, dict):
        for value in errors.values():
            msg = _first_serializer_error(value)
            if msg:
                return msg
    elif isinstance(errors, list) and errors:
        return _first_serializer_error(errors[0])
    elif errors is not None:
        return str(errors)
    return "Invalid request data"


@api_view(['GET'])
@permission_classes([AllowAny])
def health_check(request):
    """Health check verifying PostgreSQL connectivity via a parameterized/static query."""
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()
    except Exception as exc:
        return Response(
            {"status": "error", "database": "unavailable", "detail": str(exc)},
            status=status.HTTP_500_INTERNAL_SERVER_ERROR,
        )

    return Response(
        {
            "status": "ok",
            "database": "postgresql",
            "https_supported": True,
            "search_row_limit": MAX_SEARCH_ROW_LIMIT,
        },
        status=status.HTTP_200_OK,
    )


@api_view(['POST'])
@permission_classes([AllowAny])
def register(request):
    """Exercise 01 & 08: Register user with PBKDF2 password hash and create UserSession."""
    serializer = RegisterSerializer(data=request.data)
    if not serializer.is_valid():
        msg = _first_serializer_error(serializer.errors)
        code = status.HTTP_409_CONFLICT if 'already exists' in msg.lower() else status.HTTP_400_BAD_REQUEST
        return Response({"error": msg}, status=code)

    data = serializer.validated_data
    user = CustomUser.objects.create_user(
        name=data['name'],
        email=data['email'],
        password=data['password'],
        role=data['role'],
    )
    session = UserSession.create_for_user(user, request=request)
    user_data = UserSerializer(user, context={'request': request, 'token': session.token}).data
    return Response(user_data, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@permission_classes([AllowAny])
def login(request):
    """Exercise 01 & 08: Verify password hash and create server-side UserSession."""
    serializer = LoginSerializer(data=request.data)
    if not serializer.is_valid():
        return Response({"error": "Email and password are required"}, status=status.HTTP_400_BAD_REQUEST)

    email = serializer.validated_data['email'].strip().lower()
    password = serializer.validated_data['password']

    user = CustomUser.objects.filter(email__iexact=email).first()
    if not user or not user.check_password(password):
        return Response({"error": "Invalid email or password"}, status=status.HTTP_401_UNAUTHORIZED)

    session = UserSession.create_for_user(user, request=request)
    user_data = UserSerializer(user, context={'request': request, 'token': session.token}).data
    return Response(user_data, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def logout(request):
    """Exercise 08: Revoke current UserSession token (or all user sessions if all=true)."""
    revoke_all = bool((request.data or {}).get('all', False))
    if revoke_all:
        count = UserSession.objects.filter(user=request.user, is_active=True).update(is_active=False)
        return Response({"success": True, "revoked_sessions": count}, status=status.HTTP_200_OK)

    session = getattr(request, 'user_session', None) or request.auth
    if isinstance(session, UserSession):
        session.is_active = False
        session.save(update_fields=['is_active'])
    return Response({"success": True, "message": "Logged out successfully"}, status=status.HTTP_200_OK)


class SessionListView(APIView):
    """Exercise 08: Inspect active/past sessions and revoke individual tokens."""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        sessions = UserSession.objects.filter(user=request.user).order_by('-created_at')[:20]
        current = getattr(request, 'user_session', None)
        serializer = UserSessionSerializer(sessions, many=True, context={'current_session': current})
        return Response(serializer.data, status=status.HTTP_200_OK)


class SessionDetailView(APIView):
    permission_classes = [IsAuthenticated]

    def delete(self, request, pk):
        updated = UserSession.objects.filter(pk=pk, user=request.user, is_active=True).update(is_active=False)
        if not updated:
            return Response({"error": "Active session not found"}, status=status.HTTP_404_NOT_FOUND)
        return Response({"success": True, "message": f"Session {pk} revoked"}, status=status.HTTP_200_OK)


class ProfileView(APIView):
    """Exercise 07: View and update user profile (name, password, address, geo-location, avatar)."""
    permission_classes = [IsAuthenticated]
    parser_classes = [JSONParser, MultiPartParser, FormParser]

    def get(self, request):
        current_token = getattr(request.auth, 'token', None)
        data = UserSerializer(request.user, context={'request': request, 'token': current_token}).data
        return Response(data, status=status.HTTP_200_OK)

    def put(self, request):
        return self._update(request)

    def patch(self, request):
        return self._update(request)

    def _update(self, request):
        serializer = ProfileUpdateSerializer(data=request.data, context={'user': request.user})
        if not serializer.is_valid():
            return Response({"error": _first_serializer_error(serializer.errors)}, status=status.HTTP_400_BAD_REQUEST)

        user = request.user
        data = serializer.validated_data

        if 'name' in data:
            user.name = data['name']
        if 'address' in data:
            user.address = data['address']
        if 'latitude' in data:
            user.latitude = data['latitude']
        if 'longitude' in data:
            user.longitude = data['longitude']
        if data.get('new_password'):
            user.set_password(data['new_password'])
        if 'avatar' in request.FILES:
            user.avatar = request.FILES['avatar']

        user.save()
        current_token = getattr(request.auth, 'token', None)
        return Response(
            UserSerializer(user, context={'request': request, 'token': current_token}).data,
            status=status.HTTP_200_OK,
        )


class ProfileAvatarView(APIView):
    """Exercise 07: Upload or delete user profile picture."""
    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):
        avatar_file = request.FILES.get('avatar')
        if not avatar_file:
            return Response({"error": "No image file provided under 'avatar'"}, status=status.HTTP_400_BAD_REQUEST)
        if avatar_file.size > 5 * 1024 * 1024:
            return Response({"error": "Profile image must be smaller than 5 MB"}, status=status.HTTP_400_BAD_REQUEST)

        request.user.avatar = avatar_file
        request.user.save(update_fields=['avatar'])
        current_token = getattr(request.auth, 'token', None)
        return Response(
            UserSerializer(request.user, context={'request': request, 'token': current_token}).data,
            status=status.HTTP_200_OK,
        )

    def delete(self, request):
        if request.user.avatar:
            request.user.avatar.delete(save=True)
        current_token = getattr(request.auth, 'token', None)
        return Response(
            UserSerializer(request.user, context={'request': request, 'token': current_token}).data,
            status=status.HTTP_200_OK,
        )


class ProductListCreateView(APIView):
    """
    Exercise 02, 03 & 08:
    - GET supports parameterized search with enforced MAX_SEARCH_ROW_LIMIT (prepared statement).
    - POST requires authenticated pharmacist.
    """
    permission_classes = [IsPharmacistOrReadOnly]

    def get(self, request):
        search = (request.query_params.get('search') or '').strip()
        raw_limit = request.query_params.get('limit')

        if search:
            try:
                limit = int(raw_limit) if raw_limit is not None else MAX_SEARCH_ROW_LIMIT
            except ValueError:
                limit = MAX_SEARCH_ROW_LIMIT
            limit = max(1, min(limit, MAX_SEARCH_ROW_LIMIT))

            # Exercise 08: Explicit parameterized SQL (prepared statement) + search row limit
            pattern = f"%{search}%"
            with connection.cursor() as cursor:
                cursor.execute(
                    """
                    SELECT id, name, description, price, quantity, created_at
                    FROM api_product
                    WHERE name ILIKE %s OR description ILIKE %s
                    ORDER BY id DESC
                    LIMIT %s
                    """,
                    [pattern, pattern, limit],
                )
                columns = [col[0] for col in cursor.description]
                rows = [dict(zip(columns, row)) for row in cursor.fetchall()]

            for row in rows:
                if row.get('created_at') is not None:
                    row['created_at'] = row['created_at'].isoformat()

            response = Response(rows, status=status.HTTP_200_OK)
            response['X-Search-Row-Limit'] = str(limit)
            return response

        products = Product.objects.all().order_by('-id')
        if raw_limit is not None:
            try:
                limit = max(1, min(int(raw_limit), 100))
                products = products[:limit]
            except ValueError:
                pass
        serializer = ProductSerializer(products, many=True)
        response = Response(serializer.data, status=status.HTTP_200_OK)
        response['X-Search-Row-Limit'] = str(MAX_SEARCH_ROW_LIMIT)
        return response

    def post(self, request):
        serializer = ProductSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save()
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        return Response({"error": _first_serializer_error(serializer.errors)}, status=status.HTTP_400_BAD_REQUEST)


class ProductDetailView(APIView):
    permission_classes = [IsPharmacistOrReadOnly]

    def get_object(self, pk):
        return Product.objects.filter(pk=pk).first()

    def get(self, request, pk):
        product = self.get_object(pk)
        if not product:
            return Response({"error": "Product not found"}, status=status.HTTP_404_NOT_FOUND)
        return Response(ProductSerializer(product).data, status=status.HTTP_200_OK)

    def put(self, request, pk):
        product = self.get_object(pk)
        if not product:
            return Response({"error": "Product not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = ProductSerializer(product, data=request.data)
        if serializer.is_valid():
            serializer.save()
            return Response(serializer.data, status=status.HTTP_200_OK)
        return Response({"error": _first_serializer_error(serializer.errors)}, status=status.HTTP_400_BAD_REQUEST)

    def patch(self, request, pk):
        product = self.get_object(pk)
        if not product:
            return Response({"error": "Product not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = ProductSerializer(product, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response(serializer.data, status=status.HTTP_200_OK)
        return Response({"error": _first_serializer_error(serializer.errors)}, status=status.HTTP_400_BAD_REQUEST)

    def delete(self, request, pk):
        product = self.get_object(pk)
        if not product:
            return Response({"error": "Product not found"}, status=status.HTTP_404_NOT_FOUND)
        product.delete()
        return Response(
            {"success": True, "message": f"Product {pk} successfully deleted"},
            status=status.HTTP_200_OK,
        )


class OrderListCreateView(APIView):
    """
    Exercise 04 & 05:
    - GET: Retrieve all orders belonging to the authenticated client.
    - POST: Atomically validate stock, decrement quantities, and store the order in PostgreSQL.
    """
    permission_classes = [IsAuthenticated]

    def get(self, request):
        orders = (
            Order.objects.filter(user=request.user)
            .prefetch_related('items__product')
            .order_by('-created_at')
        )
        serializer = OrderSerializer(orders, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)

    def post(self, request):
        serializer = OrderCreateSerializer(data=request.data)
        if not serializer.is_valid():
            return Response({"error": _first_serializer_error(serializer.errors)}, status=status.HTTP_400_BAD_REQUEST)

        requested_items = {}
        for item in serializer.validated_data['items']:
            pid = item['product']
            qty = item['quantity']
            requested_items[pid] = requested_items.get(pid, 0) + qty

        delivery_address = (
            serializer.validated_data.get('delivery_address')
            or request.user.address
            or ''
        )

        with transaction.atomic():
            products = {
                p.id: p
                for p in Product.objects.select_for_update().filter(id__in=requested_items.keys())
            }

            if len(products) != len(requested_items):
                missing = [pid for pid in requested_items if pid not in products]
                return Response(
                    {"error": f"Product ID {missing[0]} not found"},
                    status=status.HTTP_404_NOT_FOUND,
                )

            total_price = 0.0
            for pid, qty in requested_items.items():
                product = products[pid]
                if product.quantity < qty:
                    return Response(
                        {"error": f"Insufficient stock for {product.name} ({product.quantity} available)"},
                        status=status.HTTP_409_CONFLICT,
                    )
                total_price += float(product.price) * qty

            order = Order.objects.create(
                user=request.user,
                total_price=round(total_price, 2),
                status='confirmed',
                delivery_address=delivery_address,
            )

            order_items = []
            for pid, qty in requested_items.items():
                product = products[pid]
                product.quantity -= qty
                product.save(update_fields=['quantity'])
                order_items.append(
                    OrderItem(
                        order=order,
                        product=product,
                        quantity=qty,
                        unit_price=product.price,
                    )
                )
            OrderItem.objects.bulk_create(order_items)

        order.refresh_from_db()
        return Response(OrderSerializer(order).data, status=status.HTTP_201_CREATED)
