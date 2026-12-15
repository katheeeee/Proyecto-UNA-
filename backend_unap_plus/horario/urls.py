from django.urls import path

from .views import (
    AnalizarHorarioFotoView,
    GuardarBloquesHorarioView,
    HorarioDetalleView,
    HorarioListCreateView,
)

urlpatterns = [
    path("horario/", HorarioListCreateView.as_view(), name="horario"),
    path("horario/analizar-foto/", AnalizarHorarioFotoView.as_view(), name="horario_analizar_foto"),
    path("horario/bloques/", GuardarBloquesHorarioView.as_view(), name="horario_guardar_bloques"),
    path("horario/<int:pk>/", HorarioDetalleView.as_view(), name="horario_detalle"),
]
