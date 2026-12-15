from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from cuentas.permisos import EsGestorModulo

from .models import Especialidad, HorarioAtencion, ServicioMedico
from .serializers import (
    EspecialidadSerializer,
    HorarioAtencionEscrituraSerializer,
    HorarioAtencionSerializer,
    ServicioMedicoSerializer,
)


def servicio_medico_actual():
    return ServicioMedico.objects.order_by("id").first()


class ServicioMedicoView(APIView):
    """GET (público): servicio médico con especialidades y horarios en un solo JSON."""

    permission_classes = [AllowAny]

    def get(self, request):
        servicio = servicio_medico_actual()
        if not servicio:
            return Response(
                {"servicio": None, "horarios": [], "especialidades": []}
            )

        horarios_generales = HorarioAtencion.objects.filter(
            servicio=servicio, especialidad__isnull=True
        )
        especialidades = Especialidad.objects.prefetch_related("horarios").all()
        return Response(
            {
                "servicio": ServicioMedicoSerializer(servicio).data,
                "horarios": HorarioAtencionSerializer(horarios_generales, many=True).data,
                "especialidades": EspecialidadSerializer(especialidades, many=True).data,
            }
        )


class ServicioMedicoAdminView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("medico")]

    def patch(self, request):
        servicio = servicio_medico_actual()
        if servicio is None:
            return Response(
                {"detail": "No hay servicio médico registrado."},
                status=status.HTTP_404_NOT_FOUND,
            )
        serializador = ServicioMedicoSerializer(
            servicio, data=request.data, partial=True
        )
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(serializador.data)


class EspecialidadListView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("medico")]

    def post(self, request):
        serializador = EspecialidadSerializer(data=request.data)
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(serializador.data, status=status.HTTP_201_CREATED)


class EspecialidadDetailView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("medico")]

    def patch(self, request, pk):
        especialidad = get_object_or_404(Especialidad, pk=pk)
        serializador = EspecialidadSerializer(
            especialidad, data=request.data, partial=True
        )
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(serializador.data)

    def delete(self, request, pk):
        especialidad = get_object_or_404(Especialidad, pk=pk)
        especialidad.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class HorarioMedicoListView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("medico")]

    def post(self, request):
        servicio = servicio_medico_actual()
        if servicio is None:
            return Response(
                {"detail": "No hay servicio médico registrado."},
                status=status.HTTP_404_NOT_FOUND,
            )
        serializador = HorarioAtencionEscrituraSerializer(data=request.data)
        serializador.is_valid(raise_exception=True)
        horario = serializador.save(servicio=servicio)
        return Response(
            HorarioAtencionSerializer(horario).data,
            status=status.HTTP_201_CREATED,
        )


class HorarioMedicoDetailView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("medico")]

    def patch(self, request, pk):
        horario = get_object_or_404(HorarioAtencion, pk=pk)
        serializador = HorarioAtencionEscrituraSerializer(
            horario, data=request.data, partial=True
        )
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(HorarioAtencionSerializer(horario).data)

    def delete(self, request, pk):
        horario = get_object_or_404(HorarioAtencion, pk=pk)
        horario.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
