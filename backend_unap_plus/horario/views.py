from django.utils import timezone
from rest_framework import generics

from config.utilidades import es_verdadero

from .models import BloqueHorario
from .serializers import BloqueHorarioSerializer


class HorarioListCreateView(generics.ListCreateAPIView):
    """GET: mi horario (?dia=Lunes o ?hoy=1). POST: agrega una clase."""

    serializer_class = BloqueHorarioSerializer

    def get_queryset(self):
        bloques = BloqueHorario.objects.filter(usuario=self.request.user)
        if es_verdadero(self.request.query_params.get("hoy")):
            return bloques.filter(dia=timezone.localdate().isoweekday())

        dia = self.request.query_params.get("dia")
        if dia:
            campo = BloqueHorarioSerializer().fields["dia"]
            try:
                bloques = bloques.filter(dia=campo.to_internal_value(dia))
            except Exception:
                return bloques.none()
        return bloques

    def perform_create(self, serializer):
        serializer.save(usuario=self.request.user)


class HorarioDetalleView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = BloqueHorarioSerializer

    def get_queryset(self):
        return BloqueHorario.objects.filter(usuario=self.request.user)
