from django.urls import path

from .views import (
    HorarioSocialDetailView,
    HorarioSocialListView,
    ServicioSocialAdminView,
    ServicioSocialView,
)

urlpatterns = [
    path("", ServicioSocialView.as_view(), name="servicio_social"),
    path("servicio/", ServicioSocialAdminView.as_view(), name="servicio_social_admin"),
    path("horarios/", HorarioSocialListView.as_view(), name="social_horarios"),
    path(
        "horarios/<int:pk>/",
        HorarioSocialDetailView.as_view(),
        name="social_horario_detalle",
    ),
]
