from django.urls import path

from .views import InterprovincialDetailView, InterprovincialView

urlpatterns = [
    path("interprovincial/", InterprovincialView.as_view(), name="transporte_interprovincial"),
    path(
        "interprovincial/<int:pk>/",
        InterprovincialDetailView.as_view(),
        name="transporte_interprovincial_detalle",
    ),
]
