import io
from PIL import Image
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import override_settings
from rest_framework import status
from rest_framework.test import APITestCase

from .models import CustomUser, Product, Order, UserSession


class PharmaStoreApiTests(APITestCase):
    def setUp(self):
        self.pharmacist = CustomUser.objects.create_user(
            email='pharm@test.dz',
            password='password123',
            name='Dr. Test',
            role='pharmacist',
        )
        self.client_user = CustomUser.objects.create_user(
            email='client@test.dz',
            password='password123',
            name='Client Test',
            role='client',
        )
        self.product = Product.objects.create(
            name='Paracetamol 500mg',
            description='Pain and fever relief',
            price=220.0,
            quantity=10,
        )

    def test_ex01_register_login_and_password_hash(self):
        # Password is stored hashed (Exercise 08)
        self.assertTrue(self.client_user.password.startswith('pbkdf2_sha256$'))

        # Register new client
        res = self.client.post('/api/register/', {
            'name': 'Sara Ali',
            'email': 'sara@test.dz',
            'password': 'secret123',
            'role': 'client',
        }, format='json')
        self.assertEqual(res.status_code, status.HTTP_201_CREATED)
        self.assertIn('token', res.data)
        self.assertEqual(res.data['role'], 'client')

        # Bad login fails with 401
        bad = self.client.post('/api/login/', {
            'email': 'sara@test.dz',
            'password': 'wrongpassword',
        }, format='json')
        self.assertEqual(bad.status_code, status.HTTP_401_UNAUTHORIZED)

        # Valid login returns token and creates session
        ok = self.client.post('/api/login/', {
            'email': 'sara@test.dz',
            'password': 'secret123',
        }, format='json')
        self.assertEqual(ok.status_code, status.HTTP_200_OK)
        self.assertIn('token', ok.data)

    def test_ex02_pharmacist_crud_and_role_protection(self):
        # Client cannot create product
        c_login = self.client.post('/api/login/', {'email': 'client@test.dz', 'password': 'password123'}, format='json')
        c_token = c_login.data['token']
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {c_token}')
        forbidden = self.client.post('/api/products/', {
            'name': 'Unauthorized Med',
            'description': 'Nope',
            'price': 100,
            'quantity': 5,
        }, format='json')
        self.assertEqual(forbidden.status_code, status.HTTP_403_FORBIDDEN)

        # Pharmacist can create, update, and delete
        p_login = self.client.post('/api/login/', {'email': 'pharm@test.dz', 'password': 'password123'}, format='json')
        p_token = p_login.data['token']
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {p_token}')

        created = self.client.post('/api/products/', {
            'name': 'Amoxicillin 1g',
            'description': 'Antibiotic',
            'price': 680.0,
            'quantity': 20,
        }, format='json')
        self.assertEqual(created.status_code, status.HTTP_201_CREATED)
        prod_id = created.data['id']

        updated = self.client.put(f'/api/products/{prod_id}/', {
            'name': 'Amoxicillin 1g Box',
            'description': 'Antibiotic 12 tabs',
            'price': 700.0,
            'quantity': 25,
        }, format='json')
        self.assertEqual(updated.status_code, status.HTTP_200_OK)
        self.assertEqual(updated.data['price'], 700.0)

        deleted = self.client.delete(f'/api/products/{prod_id}/')
        self.assertEqual(deleted.status_code, status.HTTP_200_OK)
        self.assertFalse(Product.objects.filter(id=prod_id).exists())

    def test_ex03_ex08_prepared_search_and_row_limit(self):
        for i in range(25):
            Product.objects.create(
                name=f'MedItem {i}',
                description='Test search row limit',
                price=100.0 + i,
                quantity=5,
            )

        # Search row limit capped at 20 even if limit=50 requested
        res = self.client.get('/api/products/?search=MedItem&limit=50')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertLessEqual(len(res.data), 20)
        self.assertEqual(res.headers.get('X-Search-Row-Limit'), '20')

        # SQL Injection payload treated safely as literal parameter
        sqli = self.client.get("/api/products/?search=' OR '1'='1")
        self.assertEqual(sqli.status_code, status.HTTP_200_OK)
        self.assertEqual(len(sqli.data), 0)

    def test_ex04_ex05_cart_order_and_history(self):
        c_login = self.client.post('/api/login/', {'email': 'client@test.dz', 'password': 'password123'}, format='json')
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {c_login.data['token']}")

        # Place order for 3 units
        order_res = self.client.post('/api/orders/', {
            'items': [{'product': self.product.id, 'quantity': 3}],
            'delivery_address': 'Constantine 2 University',
        }, format='json')
        self.assertEqual(order_res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(order_res.data['total_price'], 660.0)
        self.assertEqual(len(order_res.data['items']), 1)

        # Stock decremented
        self.product.refresh_from_db()
        self.assertEqual(self.product.quantity, 7)

        # Cannot order more than remaining stock
        over = self.client.post('/api/orders/', {
            'items': [{'product': self.product.id, 'quantity': 99}],
        }, format='json')
        self.assertEqual(over.status_code, status.HTTP_409_CONFLICT)

        # Order history returns client orders
        hist = self.client.get('/api/orders/')
        self.assertEqual(hist.status_code, status.HTTP_200_OK)
        self.assertEqual(len(hist.data), 1)
        self.assertEqual(hist.data[0]['items'][0]['product_name'], 'Paracetamol 500mg')

    @override_settings(MEDIA_ROOT='/tmp/tp3_test_media')
    def test_ex07_profile_geo_password_and_avatar(self):
        c_login = self.client.post('/api/login/', {'email': 'client@test.dz', 'password': 'password123'}, format='json')
        token = c_login.data['token']
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {token}')

        # Update name, geo-location, and password
        upd = self.client.patch('/api/profile/', {
            'name': 'Karim Updated',
            'address': 'Ali Mendjeli, Constantine',
            'latitude': 36.2461,
            'longitude': 6.5701,
            'current_password': 'password123',
            'new_password': 'newpassword123',
        }, format='json')
        self.assertEqual(upd.status_code, status.HTTP_200_OK)
        self.assertEqual(upd.data['name'], 'Karim Updated')
        self.assertAlmostEqual(upd.data['latitude'], 36.2461)

        # Upload avatar image
        img_io = io.BytesIO()
        Image.new('RGB', (64, 64), color=(13, 148, 136)).save(img_io, format='PNG')
        img_io.seek(0)
        avatar_file = SimpleUploadedFile('avatar.png', img_io.read(), content_type='image/png')

        up_avatar = self.client.post('/api/profile/avatar/', {'avatar': avatar_file}, format='multipart')
        self.assertEqual(up_avatar.status_code, status.HTTP_200_OK)
        self.assertIsNotNone(up_avatar.data['avatar_url'])

        # Login with new password works
        new_login = self.client.post('/api/login/', {'email': 'client@test.dz', 'password': 'newpassword123'}, format='json')
        self.assertEqual(new_login.status_code, status.HTTP_200_OK)

    def test_ex08_sessions_and_logout_revocation(self):
        login_res = self.client.post('/api/login/', {'email': 'client@test.dz', 'password': 'password123'}, format='json')
        token = login_res.data['token']
        self.client.credentials(HTTP_AUTHORIZATION=f'Bearer {token}')

        sessions_res = self.client.get('/api/sessions/')
        self.assertEqual(sessions_res.status_code, status.HTTP_200_OK)
        self.assertTrue(any(s['is_current'] and s['is_active'] for s in sessions_res.data))

        # Logout revokes token
        out = self.client.post('/api/logout/', {}, format='json')
        self.assertEqual(out.status_code, status.HTTP_200_OK)

        # Re-using revoked token is rejected
        after = self.client.get('/api/profile/')
        self.assertIn(after.status_code, (status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN))
