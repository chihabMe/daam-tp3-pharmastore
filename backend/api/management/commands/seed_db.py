from django.core.management.base import BaseCommand
from api.models import CustomUser, Product, Order, OrderItem, UserSession


class Command(BaseCommand):
    help = 'Seeds the database with default users, products, and sample order for TP3'

    def handle(self, *args, **options):
        self.stdout.write(self.style.NOTICE('Starting database seeding...'))

        users_data = [
            {
                "email": "pharmacist@pharmastore.dz",
                "name": "Dr. Amina Benali",
                "role": "pharmacist",
                "password": "password123",
                "address": "Constantine 2 University Pharmacy, Ali Mendjeli",
                "latitude": 36.2461,
                "longitude": 6.5701,
            },
            {
                "email": "client@pharmastore.dz",
                "name": "Karim Mansouri",
                "role": "client",
                "password": "password123",
                "address": "UV 05, Nouvelle Ville Ali Mendjeli, Constantine",
                "latitude": 36.2489,
                "longitude": 6.5642,
            },
        ]

        seeded_users = {}
        for u in users_data:
            user, created = CustomUser.objects.get_or_create(
                email=u["email"],
                defaults={
                    "name": u["name"],
                    "role": u["role"],
                    "address": u["address"],
                    "latitude": u["latitude"],
                    "longitude": u["longitude"],
                },
            )
            user.name = u["name"]
            user.role = u["role"]
            if not user.address:
                user.address = u["address"]
            if user.latitude is None:
                user.latitude = u["latitude"]
            if user.longitude is None:
                user.longitude = u["longitude"]
            user.set_password(u["password"])
            user.save()

            if not UserSession.objects.filter(user=user, is_active=True).exists():
                UserSession.create_for_user(user)

            seeded_users[u["role"]] = user
            action = "Created" if created else "Updated"
            self.stdout.write(self.style.SUCCESS(f"{action} user: {user.email} (Role: {user.role})"))

        products_data = [
            {
                "name": "Paracetamol 500mg",
                "description": "Analgesic and antipyretic for pain and fever relief.",
                "price": 220.0,
                "quantity": 85,
            },
            {
                "name": "Amoxicillin 1g",
                "description": "Broad-spectrum beta-lactam antibiotic for bacterial infections.",
                "price": 680.0,
                "quantity": 34,
            },
            {
                "name": "Ibuprofen 400mg",
                "description": "Nonsteroidal anti-inflammatory drug (NSAID) for pain and inflammation.",
                "price": 310.0,
                "quantity": 50,
            },
            {
                "name": "Cetirizine 10mg",
                "description": "Second-generation antihistamine for seasonal and perennial allergies.",
                "price": 420.0,
                "quantity": 18,
            },
            {
                "name": "Vitamin C 1000mg",
                "description": "Effervescent antioxidant tablet to support immune health.",
                "price": 550.0,
                "quantity": 60,
            },
            {
                "name": "Omeprazole 20mg",
                "description": "Proton pump inhibitor for gastroesophageal reflux and ulcers.",
                "price": 790.0,
                "quantity": 12,
            },
            {
                "name": "Augmentin 1g",
                "description": "Amoxicillin and clavulanic acid combination antibacterial.",
                "price": 1150.0,
                "quantity": 25,
            },
            {
                "name": "Ventolin Inhaler 100mcg",
                "description": "Salbutamol bronchodilator for rapid relief of asthma symptoms.",
                "price": 890.0,
                "quantity": 8,
            },
            {
                "name": "Azithromycin 500mg",
                "description": "Macrolide antibiotic for respiratory and skin infections.",
                "price": 950.0,
                "quantity": 15,
            },
            {
                "name": "Doliprane 1000mg",
                "description": "High-strength paracetamol for acute fever and headache.",
                "price": 280.0,
                "quantity": 110,
            },
        ]

        seeded_products = []
        for p in products_data:
            product, created = Product.objects.update_or_create(
                name=p["name"],
                defaults={
                    "description": p["description"],
                    "price": p["price"],
                    "quantity": p["quantity"],
                },
            )
            seeded_products.append(product)
            action = "Created" if created else "Updated"
            self.stdout.write(
                self.style.SUCCESS(f"{action} product: {product.name} ({product.price} DZD, Qty: {product.quantity})")
            )

        # Seed one sample historical order for the demo client if none exists
        client = seeded_users.get("client")
        if client and not Order.objects.filter(user=client).exists() and len(seeded_products) >= 2:
            p1, p2 = seeded_products[0], seeded_products[4]
            total = round(p1.price * 2 + p2.price * 1, 2)
            order = Order.objects.create(
                user=client,
                total_price=total,
                status="completed",
                delivery_address=client.address,
            )
            OrderItem.objects.create(order=order, product=p1, quantity=2, unit_price=p1.price)
            OrderItem.objects.create(order=order, product=p2, quantity=1, unit_price=p2.price)
            self.stdout.write(self.style.SUCCESS(f"Created sample order #{order.id} for {client.email}"))

        self.stdout.write(self.style.SUCCESS('Successfully seeded database!'))
