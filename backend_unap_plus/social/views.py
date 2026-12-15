from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from cuentas.permisos import EsGestorModulo

from .models import HorarioAtencionSocial, ServicioSocial
from .serializers import (
    HorarioAtencionSocialEscrituraSerializer,
    HorarioAtencionSocialSerializer,
    ServicioSocialSerializer,
)


def servicio_social_actual():
    return ServicioSocial.objects.order_by("id").first()


class ServicioSocialView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        servicio = servicio_social_actual()
        if not servicio:
            return Response({"servicio": None, "horarios": []})
        horarios = HorarioAtencionSocial.objects.filter(servicio=servicio)
        return Response(
            {
                "servicio": ServicioSocialSerializer(servicio).data,
                "horarios": HorarioAtencionSocialSerializer(horarios, many=True).data,
            }
        )


class ServicioSocialAdminView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("social")]

    def patch(self, request):
        servicio = servicio_social_actual()
        if servicio is None:
            return Response(
                {"detail": "No hay servicio social registrado."},
                status=status.HTTP_404_NOT_FOUND,
            )
        serializador = ServicioSocialSerializer(
            servicio, data=request.data, partial=True
        )
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(serializador.data)


class HorarioSocialListView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("social")]

    def post(self, request):
        servicio = servicio_social_actual()
        if servicio is None:
            return Response(
                {"detail": "No hay servicio social registrado."},
                status=status.HTTP_404_NOT_FOUND,
            )
        serializador = HorarioAtencionSocialEscrituraSerializer(data=request.data)
        serializador.is_valid(raise_exception=True)
        horario = serializador.save(servicio=servicio)
        return Response(
            HorarioAtencionSocialSerializer(horario).data,
            status=status.HTTP_201_CREATED,
        )


class HorarioSocialDetailView(APIView):
    def get_permissions(self):
        return [EsGestorModulo("social")]

    def patch(self, request, pk):
        horario = get_object_or_404(HorarioAtencionSocial, pk=pk)
        serializador = HorarioAtencionSocialEscrituraSerializer(
            horario, data=request.data, partial=True
        )
        serializador.is_valid(raise_exception=True)
        serializador.save()
        return Response(HorarioAtencionSocialSerializer(horario).data)

    def delete(self, request, pk):
        horario = get_object_or_404(HorarioAtencionSocial, pk=pk)
        horario.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
