from django.urls import path

from .views import ExtraviadoDetalleView, ExtraviadoListCreateView, MenuView

urlpatterns = [
    path("menu/", MenuView.as_view(), name="comedor_menu"),
    path("extraviados/", ExtraviadoListCreateView.as_view(), name="extraviados"),
    path("extraviados/<int:pk>/", ExtraviadoDetalleView.as_view(), name="extraviado_detalle"),
]
