from rest_framework import serializers
from .models import CustomUser, Product, Order, OrderItem, UserSession


class UserSerializer(serializers.ModelSerializer):
    token = serializers.SerializerMethodField()
    avatar_url = serializers.SerializerMethodField()

    class Meta:
        model = CustomUser
        fields = [
            'id',
            'name',
            'email',
            'role',
            'address',
            'latitude',
            'longitude',
            'avatar_url',
            'token',
        ]

    def get_token(self, obj):
        return self.context.get('token')

    def get_avatar_url(self, obj):
        if not obj.avatar:
            return None
        request = self.context.get('request')
        url = obj.avatar.url
        if request is not None:
            return request.build_absolute_uri(url)
        return url


class RegisterSerializer(serializers.Serializer):
    name = serializers.CharField(max_length=255)
    email = serializers.EmailField()
    password = serializers.CharField(min_length=6, write_only=True)
    role = serializers.ChoiceField(choices=['pharmacist', 'client'], default='client')

    def validate_name(self, value):
        cleaned = value.strip()
        if not cleaned:
            raise serializers.ValidationError("Name is required.")
        return cleaned

    def validate_email(self, value):
        cleaned = value.strip().lower()
        if CustomUser.objects.filter(email__iexact=cleaned).exists():
            raise serializers.ValidationError("An account with this email already exists.")
        return cleaned


class LoginSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)


class ProfileUpdateSerializer(serializers.Serializer):
    name = serializers.CharField(max_length=255, required=False)
    address = serializers.CharField(max_length=500, required=False, allow_blank=True)
    latitude = serializers.FloatField(required=False, allow_null=True)
    longitude = serializers.FloatField(required=False, allow_null=True)
    current_password = serializers.CharField(required=False, allow_blank=True, write_only=True)
    new_password = serializers.CharField(required=False, allow_blank=True, write_only=True)

    def validate_name(self, value):
        cleaned = value.strip()
        if not cleaned:
            raise serializers.ValidationError("Name cannot be blank.")
        return cleaned

    def validate(self, attrs):
        new_pw = (attrs.get('new_password') or '').strip()
        current_pw = attrs.get('current_password') or ''
        user = self.context.get('user')

        if new_pw:
            if len(new_pw) < 6:
                raise serializers.ValidationError({"new_password": "New password must be at least 6 characters."})
            if user is not None and not current_pw:
                raise serializers.ValidationError({"current_password": "Current password is required to set a new password."})
            if user is not None and not user.check_password(current_pw):
                raise serializers.ValidationError({"current_password": "Current password is incorrect."})
        return attrs


class ProductSerializer(serializers.ModelSerializer):
    name = serializers.CharField(
        error_messages={
            'required': 'Product name is required',
            'blank': 'Product name is required',
        }
    )
    description = serializers.CharField(required=False, allow_blank=True, default='')
    price = serializers.FloatField(
        error_messages={
            'required': 'Price and quantity must be valid non-negative numbers',
            'invalid': 'Price and quantity must be valid non-negative numbers',
        }
    )
    quantity = serializers.IntegerField(
        error_messages={
            'required': 'Price and quantity must be valid non-negative numbers',
            'invalid': 'Price and quantity must be valid non-negative numbers',
        }
    )

    class Meta:
        model = Product
        fields = ['id', 'name', 'description', 'price', 'quantity', 'created_at']
        read_only_fields = ['id', 'created_at']

    def validate_name(self, value):
        if not value or not value.strip():
            raise serializers.ValidationError("Product name is required")
        return value.strip()

    def validate_price(self, value):
        if value < 0:
            raise serializers.ValidationError("Price and quantity must be valid non-negative numbers")
        return value

    def validate_quantity(self, value):
        if value < 0:
            raise serializers.ValidationError("Price and quantity must be valid non-negative numbers")
        return value


class OrderItemInputSerializer(serializers.Serializer):
    product = serializers.IntegerField(min_value=1)
    quantity = serializers.IntegerField(min_value=1)


class OrderCreateSerializer(serializers.Serializer):
    items = OrderItemInputSerializer(many=True, allow_empty=False)
    delivery_address = serializers.CharField(max_length=500, required=False, allow_blank=True, default='')


class OrderItemSerializer(serializers.ModelSerializer):
    product_name = serializers.ReadOnlyField(source='product.name')

    class Meta:
        model = OrderItem
        fields = ['id', 'order', 'product', 'product_name', 'quantity', 'unit_price']


class OrderSerializer(serializers.ModelSerializer):
    items = OrderItemSerializer(many=True, read_only=True)

    class Meta:
        model = Order
        fields = ['id', 'user', 'total_price', 'status', 'delivery_address', 'created_at', 'items']


class UserSessionSerializer(serializers.ModelSerializer):
    token_preview = serializers.SerializerMethodField()
    is_current = serializers.SerializerMethodField()

    class Meta:
        model = UserSession
        fields = ['id', 'token_preview', 'device_info', 'ip_address', 'is_active', 'is_current', 'created_at', 'last_seen', 'expires_at']

    def get_token_preview(self, obj):
        return f"{obj.token[:8]}...{obj.token[-6:]}"

    def get_is_current(self, obj):
        current = self.context.get('current_session')
        return bool(current and current.pk == obj.pk)
