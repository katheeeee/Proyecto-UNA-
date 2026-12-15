from django.utils import timezone
from rest_framework.response import Response
from rest_framework.views import APIView

from actividades.models import Actividad
from actividades.serializers import ActividadSerializer
from avisos.models import Aviso
from avisos.serializers import AvisoSerializer
from cuentas.serializers import representar_usuario
from horario.models import BloqueHorario
from horario.serializers import BloqueHorarioSerializer
from recordatorios.models import Recordatorio

MAX_ACTIVIDADES = 10
MAX_AVISOS = 5


class InicioView(APIView):
    """Resumen para la pantalla de inicio de la app."""

    def get(self, request):
        usuario = request.user
        ahora = timezone.now()
        hoy = timezone.localdate()

        clases = BloqueHorario.objects.filter(usuario=usuario, dia=hoy.isoweekday())
        pendientes = Actividad.objects.filter(
            estudiante=usuario, completada=False, fecha_entrega__gte=ahora
        ).order_by("fecha_entrega")[:MAX_ACTIVIDADES]
        vencidas = Actividad.objects.filter(
            estudiante=usuario, completada=False, fecha_entrega__lt=ahora
        ).count()
        sin_leer = Recordatorio.objects.filter(
            estudiante=usuario, leido=False, fecha_hora__lte=ahora
        ).count()
        avisos = (
            Aviso.objects.filter(servicio__estado=True)
            .select_related("servicio")
            .order_by("-fecha_actualizacion", "-id")[:MAX_AVISOS]
        )

        return Response(
            {
                "usuario": representar_usuario(usuario),
                "fecha": hoy.isoformat(),
                "clases_hoy": BloqueHorarioSerializer(clases, many=True).data,
                "actividades_pendientes": ActividadSerializer(pendientes, many=True).data,
                "actividades_vencidas": vencidas,
                "recordatorios_sin_leer": sin_leer,
                "avisos_recientes": AvisoSerializer(
                    avisos, many=True, context={"request": request}
                ).data,
            }
        )
