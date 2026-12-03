# TP3 · PharmaStore (DAAM 2026–2027)

Full-stack pharmaceutical store application built with **Flutter** (`app/`) and **Django + Django REST Framework + PostgreSQL** (`backend/`) for Constantine 2 University — Department of Fundamental Computing (IFA).

## Project Structure

```text
tp3/
├── app/                      # Flutter Mobile, Web & Linux Desktop App
│   ├── assets/certs/         # Bundled SSL certificate (pharmastore.crt)
│   ├── lib/
│   │   ├── l10n/             # Multi-language localization (EN / FR / AR)
│   │   ├── models/           # User & Product models
│   │   ├── providers/        # Riverpod state (auth, products, cart, settings)
│   │   ├── screens/          # Auth, Pharmacist, Client, Settings, Profile/Map, Sessions
│   │   ├── services/         # ApiConfig, ApiService, SSL HTTP helper
│   │   └── widgets/          # Reusable inputs, buttons, API settings dialog
│   └── test/                 # Widget, mock API, and live HTTPS integration tests
├── backend/                  # Django 5 + DRF + PostgreSQL Backend
│   ├── api/                  # Models, DRF serializers, permissions, views, portal, tests
│   ├── certs/                # OpenSSL self-signed SSL cert & key (HTTPS :8443)
│   ├── config/               # Django settings & URL routing
│   ├── downloads/            # Compiled release bundles & SSL cert for LAN download
│   ├── flutter_web/          # Compiled Flutter Web app served at /app/
│   └── start_servers.sh      # Starts PostgreSQL + HTTP (:8000) + HTTPS SSL (:8443)
└── TP3.docx (1).pdf          # Assignment specification
```

## Implemented Exercises (01 – 08)

| # | Exercise | Highlights |
|---|---|---|
| 01 | **Login & Registration** | Form validation, REST API `/api/login/` & `/api/register/`, Riverpod `authProvider`, error banners |
| 02 | **Store Management** | Pharmacist dashboard, REST CRUD (`/api/products/`), stock status badges, edit/delete confirmations |
| 03 | **Store Browsing** | Client product list, search bar, dedicated `ProductDetailsScreen` |
| 04 | **Shopping Cart** | Riverpod `cartProvider`, `+`/`−`/remove controls, live total, atomic PostgreSQL checkout (`POST /api/orders/`) |
| 05 | **Order History** | Client-scoped order history (`GET /api/orders/`) with date, items, quantities, address & total |
| 06 | **Parameters** | EN/FR/AR language switcher & Dark/Light mode in `shared_preferences`; search queries saved in `flutter_secure_storage` |
| 07 | **Profile & Geo-location** | Edit name & password (`PATCH /api/profile/`), interactive `flutter_map` address picker, multipart avatar upload |
| 08 | **Security** | Parameterized SQL (`%s` prepared statements), 20-row search limit, PBKDF2 password hashes, PostgreSQL `UserSession` tokens, logout revocation, OpenSSL HTTPS (`:8443`) |

## Running Locally & Local Network Portal

1. Start PostgreSQL + Django HTTP (`:8000`) & HTTPS (`:8443`):
   ```bash
   ./backend/start_servers.sh
   ```
2. Open the **Local Network Download Portal** in your browser or phone on the same Wi-Fi:
   - Portal: `http://<YOUR_LAN_IP>:8000/` (e.g. `http://10.153.110.68:8000/`)
   - Web App: `http://<YOUR_LAN_IP>:8000/app/`
   - HTTPS API: `https://<YOUR_LAN_IP>:8443/api/health/`
3. Demo credentials:
   - **Pharmacist**: `pharmacist@pharmastore.dz` / `password123`
   - **Client**: `client@pharmastore.dz` / `password123`

## Running the Flutter App Directly

```bash
cd app
flutter pub get
flutter run -d linux
```

## Verification Tests

```bash
# Backend DRF + PostgreSQL tests
cd backend && .venv/bin/python manage.py test api --verbosity=2

# Flutter analyzer + widget + live HTTPS integration tests
cd app && flutter analyze && flutter test
```
