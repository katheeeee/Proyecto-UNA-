from django.urls import path

from .views import UsuarioAdminDetalleView, UsuarioAdminListView

urlpatterns = [
    path("usuarios/", UsuarioAdminListView.as_view(), name="admin_usuarios"),
    path("usuarios/<int:pk>/", UsuarioAdminDetalleView.as_view(), name="admin_usuario_detalle"),
]
