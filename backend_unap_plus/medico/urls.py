from django.urls import path

from .views import (
    EspecialidadDetailView,
    EspecialidadListView,
    HorarioMedicoDetailView,
    HorarioMedicoListView,
    ServicioMedicoAdminView,
    ServicioMedicoView,
)

urlpatterns = [
    path("", ServicioMedicoView.as_view(), name="servicio_medico"),
    path("servicio/", ServicioMedicoAdminView.as_view(), name="servicio_medico_admin"),
    path("especialidades/", EspecialidadListView.as_view(), name="medico_especialidades"),
    path(
        "especialidades/<int:pk>/",
        EspecialidadDetailView.as_view(),
        name="medico_especialidad_detalle",
    ),
    path("horarios/", HorarioMedicoListView.as_view(), name="medico_horarios"),
    path(
        "horarios/<int:pk>/",
        HorarioMedicoDetailView.as_view(),
        name="medico_horario_detalle",
    ),
]
