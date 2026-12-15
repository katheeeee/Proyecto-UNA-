from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path
from rest_framework.authtoken.views import obtain_auth_token

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/auth/", include("cuentas.urls")),
    path("api/admin/", include("cuentas.urls_admin")),
    path("api/", include("horario.urls")),
    path("api/", include("actividades.urls")),
    path("api/", include("recordatorios.urls")),
    path("api/servicios/", include("servicios.urls")),
    path("api/", include("avisos.urls")),
    path("api/comedor/", include("comedor.urls")),
    path("api/medico/", include("medico.urls")),
    path("api/social/", include("social.urls")),
    path("api/transporte/", include("transporte.urls")),
    path("api/", include("inicio.urls")),
    # Se conserva el endpoint que ya se usaba en Postman (usuario y contraseña).
    path("api/token/", obtain_auth_token, name="api_token"),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
