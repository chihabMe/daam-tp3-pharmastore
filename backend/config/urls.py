from django.contrib import admin
from django.urls import path, re_path, include
from django.conf import settings
from django.views.static import serve
from api.views import health_check
from api.portal_views import download_portal_view, serve_flutter_web_view, serve_download_file

urlpatterns = [
    path('admin/', admin.site.urls),
    re_path(r'^api/', include('api.urls')),
    re_path(r'^health/?$', health_check, name='root-health'),

    # Serve uploaded media files (profile avatars) in both HTTP and HTTPS Gunicorn
    re_path(r'^media/(?P<path>.*)$', serve, {'document_root': settings.MEDIA_ROOT}),

    # Download Portal
    re_path(r'^$', download_portal_view, name='portal-home'),
    re_path(r'^download/?$', download_portal_view, name='portal-download'),
    re_path(r'^downloads/(?P<filename>[^/]+)$', serve_download_file, name='download-file'),

    # Flutter Web Application
    re_path(r'^app/(?P<path>.*)$', serve_flutter_web_view, name='flutter-web'),
    re_path(r'^app/?$', serve_flutter_web_view, name='flutter-web-root'),
]
