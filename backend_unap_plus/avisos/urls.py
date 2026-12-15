from django.urls import path

from .views import AvisoDetalleView, AvisoListCreateView

urlpatterns = [
    path("avisos/", AvisoListCreateView.as_view(), name="avisos"),
    path("avisos/<int:pk>/", AvisoDetalleView.as_view(), name="aviso_detalle"),
]
