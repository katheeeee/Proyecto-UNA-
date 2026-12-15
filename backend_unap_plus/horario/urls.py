from django.urls import path

from .views import HorarioDetalleView, HorarioListCreateView

urlpatterns = [
    path("horario/", HorarioListCreateView.as_view(), name="horario"),
    path("horario/<int:pk>/", HorarioDetalleView.as_view(), name="horario_detalle"),
]
