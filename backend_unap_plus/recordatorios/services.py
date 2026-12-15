from datetime import timedelta

from django.apps import apps
from django.utils import timezone

from .models import DispositivoFCM, Recordatorio

# Anticipación de los recordatorios según el tipo de actividad.
REGLAS = {
    "evaluacion": [
        (timedelta(days=3), "en 3 días"),
        (timedelta(days=1), "mañana"),
        (timedelta(hours=2), "en 2 horas"),
    ],
    "tarea": [
        (timedelta(days=1), "mañana"),
        (timedelta(hours=2), "en 2 horas"),
    ],
    "actividad": [
        (timedelta(hours=1), "en 1 hora"),
    ],
}

ETIQUETA_TIPO = {
    "tarea": "Tarea",
    "evaluacion": "Evaluación",
    "actividad": "Actividad",
}


class RecordatorioService:
    """Programa, cancela y envía los recordatorios de las actividades."""

    def programar_recordatorios(self, actividad_id, estudiante_id, tipo, fecha_entrega):
        """Crea los recordatorios futuros de la actividad. Devuelve cuántos creó."""
        reglas = REGLAS.get(tipo)
        if not reglas:
            return 0

        Actividad = apps.get_model("actividades", "Actividad")
        actividad = Actividad.objects.filter(pk=actividad_id).first()
        if actividad is None:
            return 0

        # Se recalculan desde cero los que todavía no se enviaron.
        self.cancelar_recordatorios(actividad_id)

        ahora = timezone.now()
        nuevos = []
        for anticipacion, etiqueta in reglas:
            momento = fecha_entrega - anticipacion
            if momento <= ahora:
                continue
            nuevos.append(
                Recordatorio(
                    estudiante_id=estudiante_id,
                    actividad_id=actividad_id,
                    fecha_hora=momento,
                    mensaje=(
                        f"{ETIQUETA_TIPO[tipo]}: «{actividad.titulo}» "
                        f"({actividad.curso}) vence {etiqueta}."
                    ),
                )
            )
        Recordatorio.objects.bulk_create(nuevos)
        return len(nuevos)

    def cancelar_recordatorios(self, actividad_id):
        Recordatorio.objects.filter(actividad_id=actividad_id, enviado=False).delete()


def enviar_pendientes(notificador, ahora=None):
    """Envía por push los recordatorios que ya les toca. Devuelve cuántos envió."""
    ahora = ahora or timezone.now()
    pendientes = (
        Recordatorio.objects.filter(
            enviado=False, fecha_hora__lte=ahora, actividad__completada=False
        )
        .select_related("actividad")
        .order_by("fecha_hora")
    )

    enviados = 0
    for recordatorio in pendientes:
        tokens = list(
            DispositivoFCM.objects.filter(usuario_id=recordatorio.estudiante_id)
            .values_list("token", flat=True)
        )
        if not tokens:
            continue  # sin celular registrado: lo verá en la app

        try:
            resultado = notificador.enviar(
                tokens=tokens,
                titulo="UNA+",
                cuerpo=recordatorio.mensaje,
                datos={
                    "actividad_id": str(recordatorio.actividad_id),
                    "recordatorio_id": str(recordatorio.id),
                },
            )
        except Exception:
            continue

        if resultado["invalidos"]:
            DispositivoFCM.objects.filter(token__in=resultado["invalidos"]).delete()
        if resultado["entregados"] > 0:
            recordatorio.enviado = True
            recordatorio.save(update_fields=["enviado"])
            enviados += 1
    return enviados
