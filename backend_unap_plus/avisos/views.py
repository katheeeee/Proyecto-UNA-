from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from cuentas.permisos import EsGestorModulo, es_gestor_modulo

from .imagenes import ImagenInvalida, preparar_imagen
from .models import Aviso
from .serializers import (
    AvisoActualizarSerializer,
    AvisoEntradaSerializer,
    AvisoSerializer,
)
from .services import AvisoService


def _avisos_visibles(usuario):
    """El público solo ve avisos de servicios activos; el gestor ve todos."""
    avisos = Aviso.objects.select_related("servicio")
    if not es_gestor_modulo(usuario, "avisos"):
        avisos = avisos.filter(servicio__estado=True)
    return avisos


def _imagen_de(request):
    archivo = request.FILES.get("imagen")
    if archivo is None:
        return None
    return preparar_imagen(archivo)


def _quitar_imagen_de(request):
    valor = str(request.data.get("quitar_imagen", "")).strip().lower()
    return valor in {"1", "true", "si", "sí", "yes"}


def _respuesta_aviso(aviso, request, estado=status.HTTP_200_OK):
    return Response(
        AvisoSerializer(aviso, context={"request": request}).data,
        status=estado,
    )


class AvisoListCreateView(APIView):
    """GET (público): lista avisos (?servicio=id o nombre). POST (admin): publica."""

    def get_permissions(self):
        if self.request.method == "POST":
            return [EsGestorModulo("avisos")]
        return [AllowAny()]

    def get(self, request):
        avisos = _avisos_visibles(request.user)
        servicio = (request.query_params.get("servicio") or "").strip()
        if servicio:
            if servicio.isdigit():
                avisos = avisos.filter(servicio_id=int(servicio))
            else:
                avisos = avisos.filter(servicio__nombre__iexact=servicio)
        return Response(
            AvisoSerializer(
                avisos, many=True, context={"request": request}
            ).data
        )

    def post(self, request):
        entrada = AvisoEntradaSerializer(data=request.data)
        if not entrada.is_valid():
            return Response(
                {"error": "Faltan datos: titulo, mensaje y servicio."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            imagen = _imagen_de(request)
        except ImagenInvalida as error:
            return Response({"error": str(error)}, status=status.HTTP_400_BAD_REQUEST)
        try:
            aviso = AvisoService.registrar_aviso(
                autor=request.user, imagen=imagen, **entrada.validated_data
            )
        except ValueError as error:
            return Response({"error": str(error)}, status=status.HTTP_400_BAD_REQUEST)
        return Response(
            {
                "mensaje": "Aviso registrado correctamente.",
                "aviso": AvisoSerializer(
                    aviso, context={"request": request}
                ).data,
            },
            status=status.HTTP_201_CREATED,
        )


class AvisoDetalleView(APIView):
    """GET (público), PATCH y DELETE (administrador)."""

    def get_permissions(self):
        if self.request.method in ("PATCH", "PUT", "DELETE"):
            return [EsGestorModulo("avisos")]
        return [AllowAny()]

    def get(self, request, pk):
        aviso = get_object_or_404(_avisos_visibles(request.user), pk=pk)
        return _respuesta_aviso(aviso, request)

    def patch(self, request, pk):
        aviso = get_object_or_404(_avisos_visibles(request.user), pk=pk)
        entrada = AvisoActualizarSerializer(data=request.data)
        entrada.is_valid(raise_exception=True)
        try:
            imagen = _imagen_de(request)
        except ImagenInvalida as error:
            return Response({"error": str(error)}, status=status.HTTP_400_BAD_REQUEST)
        try:
            aviso = AvisoService.actualizar_aviso(
                aviso,
                imagen=imagen,
                quitar_imagen=imagen is None and _quitar_imagen_de(request),
                **entrada.validated_data,
            )
        except ValueError as error:
            return Response({"error": str(error)}, status=status.HTTP_400_BAD_REQUEST)
        return _respuesta_aviso(aviso, request)

    def delete(self, request, pk):
        aviso = get_object_or_404(_avisos_visibles(request.user), pk=pk)
        if aviso.imagen:
            aviso.imagen.delete(save=False)
        aviso.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
