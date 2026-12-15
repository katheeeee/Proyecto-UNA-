from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView

from config.utilidades import es_verdadero

from .models import DispositivoFCM, Recordatorio
from .serializers import DispositivoSerializer, RecordatorioSerializer


class RecordatorioListView(APIView):
    """GET: mis recordatorios. Con ?pendientes=1 solo los que ya tocan y no leí."""

    def get(self, request):
        recordatorios = Recordatorio.objects.filter(
            estudiante=request.user
        ).select_related("actividad")
        if es_verdadero(request.query_params.get("pendientes")):
            recordatorios = recordatorios.filter(
                leido=False, fecha_hora__lte=timezone.now()
            )
        recordatorios = recordatorios.order_by("-fecha_hora")
        return Response(RecordatorioSerializer(recordatorios, many=True).data)


class RecordatorioLeidoView(APIView):
    def post(self, request, pk):
        recordatorio = get_object_or_404(
            Recordatorio.objects.select_related("actividad"),
            pk=pk,
            estudiante=request.user,
        )
        recordatorio.leido = True
        recordatorio.save(update_fields=["leido"])
        return Response(RecordatorioSerializer(recordatorio).data)


class RecordatorioLeerTodosView(APIView):
    def post(self, request):
        cantidad = Recordatorio.objects.filter(
            estudiante=request.user, leido=False, fecha_hora__lte=timezone.now()
        ).update(leido=True)
        return Response({"marcados": cantidad})


class DispositivoView(APIView):
    """Registra (POST) o quita (DELETE) el token de Firebase del celular."""

    def post(self, request):
        serializer = DispositivoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        datos = serializer.validated_data
        _, creado = DispositivoFCM.objects.update_or_create(
            token=datos["token"],
            defaults={"usuario": request.user, "plataforma": datos["plataforma"]},
        )
        return Response(
            {"detail": "Dispositivo registrado."},
            status=status.HTTP_201_CREATED if creado else status.HTTP_200_OK,
        )

    def delete(self, request):
        token = request.data.get("token") if hasattr(request.data, "get") else None
        if not token:
            return Response(
                {"token": ["Este campo es obligatorio."]},
                status=status.HTTP_400_BAD_REQUEST,
            )
        DispositivoFCM.objects.filter(usuario=request.user, token=token).delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
