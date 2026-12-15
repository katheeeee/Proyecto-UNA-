from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAdminUser
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Aviso
from .serializers import (
    AvisoActualizarSerializer,
    AvisoEntradaSerializer,
    AvisoSerializer,
)
from .services import AvisoService


def _avisos_visibles(usuario):
    """El público solo ve avisos de servicios activos; el administrador ve todos."""
    avisos = Aviso.objects.select_related("servicio")
    if not usuario.is_staff:
        avisos = avisos.filter(servicio__estado=True)
    return avisos


class AvisoListCreateView(APIView):
    """GET (público): lista avisos (?servicio=id o nombre). POST (admin): publica."""

    def get_permissions(self):
        if self.request.method == "POST":
            return [IsAdminUser()]
        return [AllowAny()]

    def get(self, request):
        avisos = _avisos_visibles(request.user)
        servicio = (request.query_params.get("servicio") or "").strip()
        if servicio:
            if servicio.isdigit():
                avisos = avisos.filter(servicio_id=int(servicio))
            else:
                avisos = avisos.filter(servicio__nombre__iexact=servicio)
        return Response(AvisoSerializer(avisos, many=True).data)

    def post(self, request):
        entrada = AvisoEntradaSerializer(data=request.data)
        if not entrada.is_valid():
            return Response(
                {"error": "Faltan datos: titulo, mensaje y servicio."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            aviso = AvisoService.registrar_aviso(
                autor=request.user, **entrada.validated_data
            )
        except ValueError as error:
            return Response({"error": str(error)}, status=status.HTTP_400_BAD_REQUEST)
        return Response(
            {
                "mensaje": "Aviso registrado correctamente.",
                "aviso": AvisoSerializer(aviso).data,
            },
            status=status.HTTP_201_CREATED,
        )


class AvisoDetalleView(APIView):
    """GET (público), PATCH y DELETE (administrador)."""

    def get_permissions(self):
        if self.request.method in ("PATCH", "PUT", "DELETE"):
            return [IsAdminUser()]
        return [AllowAny()]

    def get(self, request, pk):
        aviso = get_object_or_404(_avisos_visibles(request.user), pk=pk)
        return Response(AvisoSerializer(aviso).data)

    def patch(self, request, pk):
        aviso = get_object_or_404(_avisos_visibles(request.user), pk=pk)
        entrada = AvisoActualizarSerializer(data=request.data)
        entrada.is_valid(raise_exception=True)
        try:
            aviso = AvisoService.actualizar_aviso(aviso, **entrada.validated_data)
        except ValueError as error:
            return Response({"error": str(error)}, status=status.HTTP_400_BAD_REQUEST)
        return Response(AvisoSerializer(aviso).data)

    def delete(self, request, pk):
        aviso = get_object_or_404(_avisos_visibles(request.user), pk=pk)
        aviso.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
