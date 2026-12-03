from django.urls import re_path
from . import views

urlpatterns = [
    re_path(r'^health/?$', views.health_check, name='health'),
    re_path(r'^register/?$', views.register, name='register'),
    re_path(r'^login/?$', views.login, name='login'),
    re_path(r'^logout/?$', views.logout, name='logout'),
    re_path(r'^sessions/?$', views.SessionListView.as_view(), name='session-list'),
    re_path(r'^sessions/(?P<pk>\d+)/?$', views.SessionDetailView.as_view(), name='session-detail'),
    re_path(r'^profile/?$', views.ProfileView.as_view(), name='profile'),
    re_path(r'^profile/avatar/?$', views.ProfileAvatarView.as_view(), name='profile-avatar'),
    re_path(r'^products/?$', views.ProductListCreateView.as_view(), name='product-list-create'),
    re_path(r'^products/(?P<pk>\d+)/?$', views.ProductDetailView.as_view(), name='product-detail'),
    re_path(r'^orders/?$', views.OrderListCreateView.as_view(), name='order-list-create'),
]
