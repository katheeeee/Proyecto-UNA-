import logging
import os

from django.core.cache import cache
from django.db import transaction
from django.utils import timezone
from rest_framework import generics, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.views import APIView

from config.utilidades import es_verdadero

from .ia import ErrorProveedorIA, analizar_horario
from .models import BloqueHorario
from .serializers import (
    AnalisisHorarioRespuestaSerializer,
    BloqueHorarioSerializer,
    GuardarBloquesSerializer,
)

logger = logging.getLogger(__name__)

LIMITE_ANALISIS = 5
VENTANA_ANALISIS_SEGUNDOS = 3600
TAMANO_MAXIMO_IMAGEN = 5 * 1024 * 1024
TIPOS_PERMITIDOS = {"image/jpeg": "image/jpeg", "image/png": "image/png", "image/webp": "image/webp"}
EXTENSIONES_PERMITIDAS = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".webp": "image/webp"}


class HorarioListCreateView(generics.ListCreateAPIView):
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


def _media_type(archivo):
    content_type = (getattr(archivo, "content_type", "") or "").lower().strip()
    if content_type in TIPOS_PERMITIDOS:
        return TIPOS_PERMITIDOS[content_type]
    nombre = (getattr(archivo, "name", "") or "").lower()
    for ext, media in EXTENSIONES_PERMITIDAS.items():
        if nombre.endswith(ext):
            return media
    return None


def _clave_rate_limit(user_id):
    return f"horario_analisis:{user_id}"


def _consumir_cuota_analisis(user_id):
    clave = _clave_rate_limit(user_id)
    usados = cache.get(clave)
    if usados is None:
        cache.set(clave, 1, VENTANA_ANALISIS_SEGUNDOS)
        return True
    if usados >= LIMITE_ANALISIS:
        return False
    try:
        cache.incr(clave)
    except ValueError:
        cache.set(clave, usados + 1, VENTANA_ANALISIS_SEGUNDOS)
    return True


class AnalizarHorarioFotoView(APIView):
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):
        archivo = request.FILES.get("imagen")
        if archivo is None:
            return Response({"detail": "Debes enviar una imagen del horario."}, status=status.HTTP_400_BAD_REQUEST)

        media_type = _media_type(archivo)
        if media_type is None:
            return Response(
                {"detail": "Formato no válido. Usa una imagen JPG, PNG o WEBP."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        tamano = getattr(archivo, "size", 0) or 0
        if tamano > TAMANO_MAXIMO_IMAGEN:
            return Response(
                {"detail": "La imagen supera el tamaño máximo de 5 MB."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not _consumir_cuota_analisis(request.user.id):
            return Response(
                {"detail": "Alcanzaste el límite de 5 análisis por hora. Intenta más tarde."},
                status=status.HTTP_429_TOO_MANY_REQUESTS,
            )

        imagen_bytes = archivo.read()
        if not imagen_bytes:
            return Response(
                {"detail": "La imagen está vacía o no se pudo leer."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            datos = analizar_horario(imagen_bytes, media_type)
        except ErrorProveedorIA as error:
            return Response({"detail": error.mensaje}, status=error.status_code)
        except Exception:
            logger.exception("Error inesperado al analizar la foto del horario")
            return Response(
                {"detail": "No se pudo analizar la imagen en este momento. Inténtalo de nuevo."},
                status=status.HTTP_502_BAD_GATEWAY,
            )

        serializer = AnalisisHorarioRespuestaSerializer(data=datos)
        if not serializer.is_valid():
            return Response(
                {"detail": "No se pudo interpretar el horario detectado. Intenta con otra foto o regístralo manualmente."},
                status=status.HTTP_422_UNPROCESSABLE_ENTITY,
            )

        return Response(serializer.data, status=status.HTTP_200_OK)


class GuardarBloquesHorarioView(APIView):
    def post(self, request):
        serializer = GuardarBloquesSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        bloques = serializer.validated_data["bloques"]
        with transaction.atomic():
            BloqueHorario.objects.filter(usuario=request.user).delete()
            creados = []
            for bloque in bloques:
                creados.append(
                    BloqueHorario(
                        usuario=request.user,
                        curso=bloque["curso"],
                        aula=bloque.get("aula") or "",
                        docente="",
                        dia=bloque["dia"],
                        hora_inicio=bloque["hora_inicio"],
                        hora_fin=bloque["hora_fin"],
                    )
                )
            if creados:
                BloqueHorario.objects.bulk_create(creados)
        guardados = BloqueHorario.objects.filter(usuario=request.user)
        salida = BloqueHorarioSerializer(guardados, many=True)
        return Response({"bloques": salida.data}, status=status.HTTP_201_CREATED)
