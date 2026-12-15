from datetime import time, timedelta

import pytest
from django.utils import timezone

from actividades.models import Actividad
from avisos.models import Aviso
from horario.models import BloqueHorario
from recordatorios.models import Recordatorio

pytestmark = pytest.mark.django_db


def test_inicio_exige_sesion(cliente):
    assert cliente.get("/api/inicio/").status_code == 401


def test_inicio_vacio_para_un_estudiante_nuevo(cliente_estudiante):
    respuesta = cliente_estudiante.get("/api/inicio/")

    assert respuesta.status_code == 200
    assert respuesta.data["usuario"]["rol"] == "estudiante"
    assert respuesta.data["clases_hoy"] == []
    assert respuesta.data["actividades_pendientes"] == []
    assert respuesta.data["actividades_vencidas"] == 0
    assert respuesta.data["recordatorios_sin_leer"] == 0
    assert respuesta.data["avisos_recientes"] == []


def test_inicio_resume_clases_actividades_recordatorios_y_avisos(
    cliente_estudiante, estudiante, otro_estudiante, servicio_activo, servicio_inactivo
):
    ahora = timezone.now()
    hoy = timezone.localdate().isoweekday()
    BloqueHorario.objects.create(
        usuario=estudiante, curso="Redes", dia=hoy,
        hora_inicio=time(8, 0), hora_fin=time(9, 40),
    )
    BloqueHorario.objects.create(
        usuario=otro_estudiante, curso="Ajena", dia=hoy,
        hora_inicio=time(8, 0), hora_fin=time(9, 40),
    )
    proxima = Actividad.objects.create(
        estudiante=estudiante, titulo="Próxima", curso="Redes", tipo="tarea",
        fecha_entrega=ahora + timedelta(days=2),
    )
    Actividad.objects.create(
        estudiante=estudiante, titulo="Vencida", curso="Redes", tipo="tarea",
        fecha_entrega=ahora - timedelta(days=1),
    )
    Actividad.objects.create(
        estudiante=estudiante, titulo="Hecha", curso="Redes", tipo="tarea",
        fecha_entrega=ahora + timedelta(days=1), completada=True,
    )
    Recordatorio.objects.create(
        estudiante=estudiante, actividad=proxima,
        fecha_hora=ahora - timedelta(hours=1), mensaje="Ya toca",
    )
    Aviso.objects.create(titulo="Visible", mensaje="m" * 12, servicio=servicio_activo)
    Aviso.objects.create(titulo="Oculto", mensaje="m" * 12, servicio=servicio_inactivo)

    respuesta = cliente_estudiante.get("/api/inicio/")

    assert [c["curso"] for c in respuesta.data["clases_hoy"]] == ["Redes"]
    assert [a["titulo"] for a in respuesta.data["actividades_pendientes"]] == ["Próxima"]
    assert respuesta.data["actividades_vencidas"] == 1
    assert respuesta.data["recordatorios_sin_leer"] == 1
    assert [a["titulo"] for a in respuesta.data["avisos_recientes"]] == ["Visible"]
