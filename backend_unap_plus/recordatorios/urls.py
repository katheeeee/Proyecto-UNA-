from django.urls import path

from .views import (
    DispositivoView,
    RecordatorioLeerTodosView,
    RecordatorioLeidoView,
    RecordatorioListView,
)

urlpatterns = [
    path("recordatorios/", RecordatorioListView.as_view(), name="recordatorios"),
    path("recordatorios/leer-todos/", RecordatorioLeerTodosView.as_view(), name="recordatorios_leer_todos"),
    path("recordatorios/<int:pk>/leido/", RecordatorioLeidoView.as_view(), name="recordatorio_leido"),
    path("dispositivos/", DispositivoView.as_view(), name="dispositivos"),
]
