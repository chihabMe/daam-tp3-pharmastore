import mimetypes
import socket
from pathlib import Path
from django.http import HttpResponse, Http404, FileResponse

BASE_DIR = Path(__file__).resolve().parent.parent
FLUTTER_WEB_DIR = BASE_DIR / 'flutter_web'
DOWNLOADS_DIR = BASE_DIR / 'downloads'


def _format_size(path: Path) -> str:
    if not path.exists():
        return 'Not built'
    size = path.stat().st_size
    if size >= 1024 * 1024:
        return f"{size / (1024 * 1024):.1f} MB"
    return f"{max(1, size // 1024)} KB"


def _detect_lan_ip() -> str:
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(('8.8.8.8', 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return '127.0.0.1'


def download_portal_view(request):
    host = request.get_host()
    is_https = request.is_secure() or request.META.get('HTTP_X_FORWARDED_PROTO') == 'https'
    scheme = 'https' if is_https else 'http'
    is_local = host.startswith('127.0.0.1') or host.startswith('localhost')

    if is_local:
        lan_ip = _detect_lan_ip()
        portal_url = f"http://{lan_ip}:8000/"
        app_url = f"http://{lan_ip}:8000/app/"
        api_url = f"https://{lan_ip}:8443/api/"
        env_label = "Local Network Mode"
    else:
        portal_url = f"{scheme}://{host}/"
        app_url = f"{scheme}://{host}/app/"
        api_url = f"{scheme}://{host}/api/"
        env_label = f"Cloud Production · {host}"

    linux_pkg = DOWNLOADS_DIR / 'pharmastore-linux-desktop.tar.gz'
    web_pkg = DOWNLOADS_DIR / 'pharmastore-web-app.zip'
    apk_pkg = DOWNLOADS_DIR / 'pharmastore-android.apk'
    cert_pkg = DOWNLOADS_DIR / 'pharmastore.crt'

    apk_card = ""
    if apk_pkg.exists():
        apk_card = f"""
            <div class="card featured">
                <div class="card-tag">MOBILE · ANDROID</div>
                <div class="card-icon green">🤖</div>
                <h2>Android APK</h2>
                <p>
                    Install the native Flutter mobile application on any Android phone. Pre-configured with HTTPS REST API access &amp; offline map support.
                </p>
                <a href="/downloads/pharmastore-android.apk" class="btn btn-primary" download>
                    <span>Download APK ({_format_size(apk_pkg)})</span>
                </a>
            </div>
        """

    cert_card = ""
    if cert_pkg.exists():
        cert_card = f"""
            <div class="card">
                <div class="card-tag">SECURITY · SSL/TLS</div>
                <div class="card-icon amber">🔒</div>
                <h2>SSL Certificate (.crt)</h2>
                <p>
                    X.509 certificate for local HTTPS verification (Exercise 08). Production traffic uses trusted TLS automatically.
                </p>
                <a href="/downloads/pharmastore.crt" class="btn btn-outline" download>
                    <span>Download Cert ({_format_size(cert_pkg)})</span>
                </a>
            </div>
        """

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PharmaStore · Mobile &amp; Web App Download Portal</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <style>
        :root {{
            --primary: #0D9488;
            --primary-dark: #0F766E;
            --accent: #2563EB;
            --bg: #F8FAFC;
            --card-bg: #FFFFFF;
            --text-main: #0F172A;
            --text-muted: #64748B;
            --border: #E2E8F0;
        }}
        * {{
            box-sizing: border-box;
            margin: 0;
            padding: 0;
            font-family: 'Plus Jakarta Sans', system-ui, -apple-system, sans-serif;
        }}
        body {{
            background: radial-gradient(circle at top right, #CCFBF1 0%, #F8FAFC 42%, #EFF6FF 100%);
            color: var(--text-main);
            min-height: 100vh;
            padding: 44px 20px;
        }}
        .container {{
            max-width: 1120px;
            margin: 0 auto;
        }}
        .header {{
            text-align: center;
            margin-bottom: 42px;
        }}
        .badge-row {{
            display: flex;
            justify-content: center;
            gap: 10px;
            flex-wrap: wrap;
            margin-bottom: 18px;
        }}
        .badge {{
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 6px 14px;
            background: white;
            border: 1px solid var(--border);
            border-radius: 999px;
            font-size: 13px;
            font-weight: 700;
            color: var(--primary-dark);
            box-shadow: 0 2px 6px rgba(0,0,0,0.03);
        }}
        .badge.pulse::before {{
            content: '';
            width: 8px;
            height: 8px;
            background: #10B981;
            border-radius: 50%;
            display: inline-block;
            box-shadow: 0 0 0 3px rgba(16, 185, 129, 0.25);
        }}
        h1 {{
            font-size: clamp(32px, 5vw, 48px);
            font-weight: 800;
            letter-spacing: -0.035em;
            margin-bottom: 14px;
        }}
        h1 span {{
            color: var(--primary);
        }}
        .subtitle {{
            font-size: 17px;
            color: var(--text-muted);
            max-width: 720px;
            margin: 0 auto 24px auto;
            line-height: 1.6;
        }}
        .hero-actions {{
            display: flex;
            justify-content: center;
            gap: 14px;
            flex-wrap: wrap;
            margin-bottom: 24px;
        }}
        .network-bar {{
            background: white;
            border: 1px solid #99F6E4;
            border-radius: 14px;
            padding: 12px 22px;
            display: inline-flex;
            align-items: center;
            gap: 16px;
            flex-wrap: wrap;
            justify-content: center;
            font-size: 13px;
            color: var(--primary-dark);
            font-weight: 600;
            box-shadow: 0 4px 12px rgba(13, 148, 136, 0.08);
        }}
        .grid {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin-bottom: 36px;
        }}
        .card {{
            background: var(--card-bg);
            border: 1px solid var(--border);
            border-radius: 20px;
            padding: 26px;
            box-shadow: 0 10px 25px -5px rgba(0,0,0,0.04);
            display: flex;
            flex-direction: column;
            transition: transform 0.2s ease, box-shadow 0.2s ease;
        }}
        .card.featured {{
            border-color: #5EEAD4;
            box-shadow: 0 14px 30px -8px rgba(13, 148, 136, 0.16);
        }}
        .card:hover {{
            transform: translateY(-4px);
            box-shadow: 0 20px 30px -10px rgba(13, 148, 136, 0.14);
        }}
        .card-tag {{
            font-size: 11px;
            font-weight: 800;
            letter-spacing: 0.06em;
            color: var(--primary-dark);
            margin-bottom: 12px;
        }}
        .card-icon {{
            width: 50px;
            height: 50px;
            border-radius: 14px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 24px;
            margin-bottom: 14px;
        }}
        .card-icon.teal {{ background: #CCFBF1; color: #0D9488; }}
        .card-icon.blue {{ background: #DBEAFE; color: #2563EB; }}
        .card-icon.purple {{ background: #F3E8FF; color: #9333EA; }}
        .card-icon.green {{ background: #DCFCE7; color: #16A34A; }}
        .card-icon.amber {{ background: #FEF3C7; color: #D97706; }}
        .card h2 {{
            font-size: 20px;
            font-weight: 800;
            margin-bottom: 10px;
        }}
        .card p {{
            font-size: 14px;
            color: var(--text-muted);
            line-height: 1.55;
            margin-bottom: 22px;
            flex-grow: 1;
        }}
        .btn {{
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 10px;
            padding: 13px 20px;
            border-radius: 12px;
            font-size: 14px;
            font-weight: 700;
            text-decoration: none;
            transition: all 0.2s ease;
            cursor: pointer;
            border: none;
        }}
        .btn-primary {{
            background: var(--primary);
            color: white;
            box-shadow: 0 4px 12px rgba(13, 148, 136, 0.28);
        }}
        .btn-primary:hover {{
            background: var(--primary-dark);
        }}
        .btn-outline {{
            background: white;
            color: var(--text-main);
            border: 1.5px solid var(--border);
        }}
        .btn-outline:hover {{
            background: #F1F5F9;
            border-color: #CBD5E1;
        }}
        .qr-section {{
            background: white;
            border: 1px solid var(--border);
            border-radius: 20px;
            padding: 28px;
            margin-bottom: 36px;
            display: flex;
            align-items: center;
            gap: 28px;
            box-shadow: 0 10px 25px -5px rgba(0,0,0,0.04);
            flex-wrap: wrap;
        }}
        .qr-box {{
            background: #F8FAFC;
            padding: 16px;
            border-radius: 16px;
            border: 1px solid var(--border);
            text-align: center;
        }}
        .qr-info {{
            flex: 1;
            min-width: 260px;
        }}
        .qr-info h3 {{
            font-size: 20px;
            font-weight: 800;
            margin-bottom: 8px;
        }}
        .qr-info p {{
            color: var(--text-muted);
            font-size: 14px;
            line-height: 1.6;
            margin-bottom: 12px;
        }}
        .credentials-box {{
            background: #F1F5F9;
            border-radius: 14px;
            padding: 18px;
            margin-top: 14px;
            display: flex;
            gap: 16px;
            flex-wrap: wrap;
        }}
        .cred-item {{
            flex: 1;
            min-width: 220px;
        }}
        .cred-item strong {{
            display: block;
            font-size: 13px;
            color: var(--text-main);
            margin-bottom: 6px;
        }}
        .cred-item code {{
            background: white;
            padding: 4px 8px;
            border-radius: 6px;
            border: 1px solid var(--border);
            font-size: 12px;
            color: var(--primary-dark);
            font-weight: 600;
        }}
        .features-box {{
            background: white;
            border: 1px solid var(--border);
            border-radius: 20px;
            padding: 28px;
            margin-bottom: 36px;
        }}
        .features-box h3 {{
            font-size: 20px;
            font-weight: 800;
            margin-bottom: 16px;
        }}
        .features-grid {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(230px, 1fr));
            gap: 14px;
        }}
        .feat-item {{
            padding: 14px;
            border-radius: 12px;
            background: #F8FAFC;
            border: 1px solid var(--border);
            font-size: 13px;
            line-height: 1.5;
        }}
        .feat-item strong {{
            display: block;
            color: var(--primary-dark);
            margin-bottom: 4px;
        }}
        .api-details {{
            background: #0F172A;
            color: #F8FAFC;
            border-radius: 20px;
            padding: 28px;
            margin-bottom: 32px;
        }}
        .api-details h3 {{
            font-size: 20px;
            font-weight: 800;
            margin-bottom: 16px;
        }}
        .endpoint-grid {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
            gap: 12px;
        }}
        .endpoint-card {{
            background: rgba(255,255,255,0.06);
            border: 1px solid rgba(255,255,255,0.1);
            border-radius: 12px;
            padding: 14px;
            font-size: 13px;
        }}
        .method {{
            font-weight: 800;
            padding: 2px 8px;
            border-radius: 6px;
            font-size: 11px;
            margin-right: 8px;
            display: inline-block;
        }}
        .method.post {{ background: #10B981; color: white; }}
        .method.get {{ background: #3B82F6; color: white; }}
        .method.put {{ background: #F59E0B; color: white; }}
        .method.delete {{ background: #EF4444; color: white; }}
        .endpoint-url {{
            font-family: monospace;
            color: #E2E8F0;
        }}
        footer {{
            text-align: center;
            font-size: 13px;
            color: var(--text-muted);
            margin-top: 24px;
        }}
    </style>
    <script src="https://cdn.jsdelivr.net/npm/qrcodejs@1.0.0/qrcode.min.js"></script>
</head>
<body>
    <div class="container">
        <header class="header">
            <div class="badge-row">
                <span class="badge pulse">API Online · {env_label}</span>
                <span class="badge">Django 5 + DRF</span>
                <span class="badge">PostgreSQL 16</span>
                <span class="badge">Flutter 3 (Ex 01–08)</span>
            </div>
            <h1>PharmaStore <span>Pharmacy Platform</span></h1>
            <p class="subtitle">
                Complete mobile &amp; web pharmaceutical store for Constantine 2 University (Department of Fundamental Computing · IFA · DAAM 2026–2027). Browse medicines, manage stock, place orders, customize themes/languages, pick delivery locations on map, and manage active sessions.
            </p>
            <div class="hero-actions">
                <a href="/app/" class="btn btn-primary" target="_blank">🌐 Launch Web App</a>
                {"<a href='/downloads/pharmastore-android.apk' class='btn btn-outline' download>🤖 Download Android APK</a>" if apk_pkg.exists() else ""}
            </div>
            <div class="network-bar">
                <span>🔗 <strong>Portal:</strong> <code>{portal_url}</code></span>
                <span>⚡ <strong>API:</strong> <code>{api_url}</code></span>
            </div>
        </header>

        <section class="grid">
            {apk_card}

            <div class="card featured">
                <div class="card-tag">INSTANT · BROWSER</div>
                <div class="card-icon teal">🌐</div>
                <h2>Flutter Web App</h2>
                <p>
                    Open the full Flutter application directly in Chrome, Safari, or mobile browsers with automatic HTTPS API connection.
                </p>
                <a href="/app/" class="btn btn-primary" target="_blank">
                    <span>Open /app/</span> &rarr;
                </a>
            </div>

            <div class="card">
                <div class="card-tag">DESKTOP · LINUX X64</div>
                <div class="card-icon blue">🐧</div>
                <h2>Linux Desktop App</h2>
                <p>
                    Native Linux x64 standalone release bundle. Extract and run <code>./tp3</code> on your desktop.
                </p>
                <a href="/downloads/pharmastore-linux-desktop.tar.gz" class="btn btn-outline" download>
                    <span>Download (.tar.gz, {_format_size(linux_pkg)})</span>
                </a>
            </div>

            <div class="card">
                <div class="card-tag">ARCHIVE · STATIC WEB</div>
                <div class="card-icon purple">📦</div>
                <h2>Web App Archive</h2>
                <p>
                    Compiled Flutter Web static bundle ready for offline distribution or self-hosting.
                </p>
                <a href="/downloads/pharmastore-web-app.zip" class="btn btn-outline" download>
                    <span>Download (.zip, {_format_size(web_pkg)})</span>
                </a>
            </div>

            {cert_card}
        </section>

        <section class="qr-section">
            <div class="qr-box">
                <div id="qrcode"></div>
                <div style="margin-top:10px; font-size:12px; font-weight:700; color:var(--text-muted);">SCAN TO DOWNLOAD</div>
            </div>
            <div class="qr-info">
                <h3>Open or Download on Any Phone</h3>
                <p>
                    Scan this QR code with your smartphone camera to open this download page, install the Android APK, or launch the web app immediately.
                </p>
                <p>
                    Landing Page: <a href="{portal_url}" style="color:var(--primary); font-weight:700;">{portal_url}</a><br>
                    Web App: <a href="{app_url}" style="color:var(--primary); font-weight:700;">{app_url}</a>
                </p>
                <div class="credentials-box">
                    <div class="cred-item">
                        <strong>👨‍⚕️ Pharmacist Account (Store CRUD):</strong>
                        <code>pharmacist@pharmastore.dz</code> / <code>password123</code>
                    </div>
                    <div class="cred-item">
                        <strong>👤 Client Account (Browse, Cart &amp; Orders):</strong>
                        <code>client@pharmastore.dz</code> / <code>password123</code>
                    </div>
                </div>
            </div>
        </section>

        <section class="features-box">
            <h3>✅ Completed TP3 Modules (Exercises 01 – 08)</h3>
            <div class="features-grid">
                <div class="feat-item"><strong>01 · Authentication</strong>Login &amp; registration forms, Riverpod auth state, token retrieval &amp; error feedback.</div>
                <div class="feat-item"><strong>02 · Store Management</strong>Pharmacist dashboard, medicine CRUD, stock status badges &amp; delete confirmation.</div>
                <div class="feat-item"><strong>03 · Store Browsing</strong>Client catalog list, instant search, and dedicated Product Details screen.</div>
                <div class="feat-item"><strong>04 · Shopping Cart</strong>Riverpod cart state, +/− quantity controls, total price &amp; PostgreSQL checkout.</div>
                <div class="feat-item"><strong>05 · Order History</strong>Client-scoped past &amp; current orders with items, quantities, date &amp; total.</div>
                <div class="feat-item"><strong>06 · Parameters</strong>EN/FR/AR language switcher &amp; Dark/Light mode in SharedPreferences; search history in SecureStorage.</div>
                <div class="feat-item"><strong>07 · Profile &amp; Geo-location</strong>Edit name/password, interactive map address picker &amp; profile picture upload.</div>
                <div class="feat-item"><strong>08 · Security</strong>Prepared SQL queries, 20-row search cap, PBKDF2 hashes, PostgreSQL sessions, logout &amp; HTTPS.</div>
            </div>
        </section>

        <section class="api-details">
            <h3>⚡ Django REST Framework Endpoints</h3>
            <div class="endpoint-grid">
                <div class="endpoint-card">
                    <span class="method post">POST</span>
                    <span class="endpoint-url">/api/register/ · /api/login/</span>
                    <div style="margin-top:6px; color:#CBD5E1;">PBKDF2 password hashing &amp; UserSession token</div>
                </div>
                <div class="endpoint-card">
                    <span class="method get">GET</span>
                    <span class="endpoint-url">/api/products/?search=&amp;limit=20</span>
                    <div style="margin-top:6px; color:#CBD5E1;">Prepared SQL search with 20-row cap</div>
                </div>
                <div class="endpoint-card">
                    <span class="method post">POST</span>
                    <span class="method put">PUT</span>
                    <span class="method delete">DEL</span>
                    <span class="endpoint-url">/api/products/</span>
                    <div style="margin-top:6px; color:#CBD5E1;">Role-protected pharmacist inventory CRUD</div>
                </div>
                <div class="endpoint-card">
                    <span class="method post">POST</span>
                    <span class="method get">GET</span>
                    <span class="endpoint-url">/api/orders/</span>
                    <div style="margin-top:6px; color:#CBD5E1;">Atomic stock checkout &amp; client order history</div>
                </div>
                <div class="endpoint-card">
                    <span class="method put">PATCH</span>
                    <span class="method post">POST</span>
                    <span class="endpoint-url">/api/profile/ · /api/profile/avatar/</span>
                    <div style="margin-top:6px; color:#CBD5E1;">Profile edits, map coordinates &amp; picture upload</div>
                </div>
                <div class="endpoint-card">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                    <span class="endpoint-url">/api/sessions/ · /api/logout/</span>
                    <div style="margin-top:6px; color:#CBD5E1;">Active session management &amp; token revocation</div>
                </div>
            </div>
        </section>

        <footer>
            DAAM Unit · Master IFA · Constantine 2 University · Academic Year 2026–2027
        </footer>
    </div>

    <script>
        try {{
            new QRCode(document.getElementById("qrcode"), {{
                text: "{portal_url}",
                width: 148,
                height: 148,
                colorDark : "#0F172A",
                colorLight : "#F8FAFC",
                correctLevel : QRCode.CorrectLevel.M
            }});
        }} catch(e) {{}}
    </script>
</body>
</html>
"""
    return HttpResponse(html, content_type='text/html; charset=utf-8')


def serve_flutter_web_view(request, path=''):
    """Serves Flutter web application files directly from the flutter_web build directory."""
    if not path or path.strip() == '':
        path = 'index.html'

    file_path = FLUTTER_WEB_DIR / path
    if not file_path.exists() or file_path.is_dir():
        file_path = FLUTTER_WEB_DIR / 'index.html'

    if not file_path.exists():
        raise Http404("Flutter web application not compiled yet.")

    mime_type, _ = mimetypes.guess_type(str(file_path))
    if mime_type is None:
        if str(file_path).endswith('.wasm'):
            mime_type = 'application/wasm'
        elif str(file_path).endswith(('.js', '.mjs')):
            mime_type = 'application/javascript'
        else:
            mime_type = 'application/octet-stream'

    response = FileResponse(open(file_path, 'rb'), content_type=mime_type)
    if path.endswith(('.js', '.mjs', '.wasm', '.png', '.jpg', '.ttf', '.otf')):
        response['Cache-Control'] = 'public, max-age=3600'
    else:
        response['Cache-Control'] = 'no-cache, no-store, must-revalidate'
    return response


def serve_download_file(request, filename):
    """Serves downloadable binary packages and SSL cert."""
    file_path = DOWNLOADS_DIR / filename
    if not file_path.exists():
        raise Http404(f"Download package '{filename}' not found.")

    return FileResponse(open(file_path, 'rb'), as_attachment=True, filename=filename)
