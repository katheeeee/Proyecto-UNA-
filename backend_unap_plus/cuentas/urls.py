from django.urls import path

from .views import (
    CambiarContrasenaView,
    LoginView,
    LogoutView,
    PerfilView,
    RegistroView,
)
from .google_auth import LoginGoogleView

urlpatterns = [
    path("registro/", RegistroView.as_view(), name="registro"),
    path("login/", LoginView.as_view(), name="login"),
    path("google/", LoginGoogleView.as_view(), name="login_google"),
    path("logout/", LogoutView.as_view(), name="logout"),
    path("perfil/", PerfilView.as_view(), name="perfil"),
    path("cambiar-contrasena/", CambiarContrasenaView.as_view(), name="cambiar_contrasena"),
]
