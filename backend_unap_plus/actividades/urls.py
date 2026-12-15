from django.urls import path

from .views import ActividadDetalleView, ActividadListCreateView

urlpatterns = [
    path("actividades/", ActividadListCreateView.as_view(), name="actividades"),
    path("actividades/<int:pk>/", ActividadDetalleView.as_view(), name="actividad_detalle"),
]
