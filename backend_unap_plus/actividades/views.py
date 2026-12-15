from datetime import timedelta

from django.utils import timezone
from rest_framework import generics, status
from rest_framework.response import Response
from rest_framework.views import APIView

from config.utilidades import es_verdadero
from recordatorios.services import RecordatorioService

from .models import Actividad
from .serializers import ActividadRegistroSerializer, ActividadSerializer
from .services import ActividadService, DatosInvalidos


def _servicio():
    return ActividadService(servicio_recordatorios=RecordatorioService())


class ActividadListCreateView(APIView):
    """GET: mis actividades. POST: registra una actividad nueva."""

    def get(self, request):
        actividades = Actividad.objects.filter(estudiante=request.user)

        tipo = request.query_params.get("tipo")
        if tipo:
            actividades = actividades.filter(tipo=tipo)

        curso = request.query_params.get("curso")
        if curso:
            actividades = actividades.filter(curso__iexact=curso)

        if es_verdadero(request.query_params.get("pendientes")):
            actividades = actividades.filter(completada=False)

        dias = request.query_params.get("proximos")
        if dias and dias.isdigit():
            ahora = timezone.now()
            actividades = actividades.filter(
                fecha_entrega__gte=ahora,
                fecha_entrega__lte=ahora + timedelta(days=int(dias)),
            )

        actividades = actividades.order_by("fecha_entrega")
        return Response(ActividadSerializer(actividades, many=True).data)

    def post(self, request):
        serializer = ActividadRegistroSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        datos = dict(serializer.validated_data)
        datos["estudiante"] = request.user

        try:
            resultado = _servicio().registrar_actividad(datos)
        except DatosInvalidos as error:
            return Response(error.errores, status=status.HTTP_400_BAD_REQUEST)

        return Response(
            {
                "mensaje": "Actividad registrada correctamente",
                "actividad": ActividadSerializer(resultado["actividad"]).data,
                "recordatorios_programados": resultado["recordatorios_programados"],
            },
            status=status.HTTP_201_CREATED,
        )


class ActividadDetalleView(generics.RetrieveUpdateDestroyAPIView):
    """Ver, editar (PUT/PATCH, también marcar completada) o borrar una actividad propia."""

    serializer_class = ActividadSerializer

    def get_queryset(self):
        return Actividad.objects.filter(estudiante=self.request.user)

    def perform_update(self, serializer):
        actividad = serializer.save()
        _servicio().sincronizar_recordatorios(
            actividad, serializer.validated_data.keys()
        )
