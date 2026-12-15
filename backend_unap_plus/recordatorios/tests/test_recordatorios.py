from datetime import timedelta
from io import StringIO

import pytest
from django.core.management import call_command
from django.utils import timezone

from actividades.models import Actividad
from recordatorios.models import DispositivoFCM, Recordatorio
from recordatorios.services import RecordatorioService, enviar_pendientes

pytestmark = pytest.mark.django_db


def crear_actividad(estudiante, **cambios):
    datos = {
        "estudiante": estudiante,
        "titulo": "Examen parcial",
        "curso": "Redes",
        "tipo": "evaluacion",
        "fecha_entrega": timezone.now() + timedelta(days=5),
    }
    datos.update(cambios)
    return Actividad.objects.create(**datos)


def crear_recordatorio(actividad, horas, **cambios):
    datos = {
        "estudiante": actividad.estudiante,
        "actividad": actividad,
        "fecha_hora": timezone.now() + timedelta(hours=horas),
        "mensaje": f"Aviso a {horas} h",
    }
    datos.update(cambios)
    return Recordatorio.objects.create(**datos)


class NotificadorFalso:
    def __init__(self, entregados=1, invalidos=None):
        self.entregados = entregados
        self.invalidos = invalidos or []
        self.envios = []

    def enviar(self, tokens, titulo, cuerpo, datos=None):
        self.envios.append((list(tokens), cuerpo, datos))
        return {"entregados": self.entregados, "invalidos": self.invalidos}


# ------------------------------- Servicio -------------------------------


def test_programar_segun_el_tipo(estudiante):
    servicio = RecordatorioService()
    for tipo, esperado in (("evaluacion", 3), ("tarea", 2), ("actividad", 1)):
        actividad = crear_actividad(estudiante, tipo=tipo)
        creados = servicio.programar_recordatorios(
            actividad.id, estudiante.id, tipo, actividad.fecha_entrega
        )
        assert creados == esperado, tipo


def test_tipo_desconocido_no_programa_nada(estudiante):
    actividad = crear_actividad(estudiante)

    creados = RecordatorioService().programar_recordatorios(
        actividad.id, estudiante.id, "otro", actividad.fecha_entrega
    )

    assert creados == 0


def test_actividad_inexistente_no_programa_nada(estudiante):
    creados = RecordatorioService().programar_recordatorios(
        9999, estudiante.id, "tarea", timezone.now() + timedelta(days=3)
    )

    assert creados == 0


def test_reprogramar_no_duplica_y_respeta_los_ya_enviados(estudiante):
    actividad = crear_actividad(estudiante)
    servicio = RecordatorioService()
    servicio.programar_recordatorios(
        actividad.id, estudiante.id, "evaluacion", actividad.fecha_entrega
    )
    primero = Recordatorio.objects.order_by("fecha_hora").first()
    primero.enviado = True
    primero.save()

    servicio.programar_recordatorios(
        actividad.id, estudiante.id, "evaluacion", actividad.fecha_entrega
    )

    # 1 ya enviado (se conserva) + 3 nuevos (los no enviados se recalculan)
    assert Recordatorio.objects.filter(actividad=actividad).count() == 4


def test_cancelar_solo_borra_los_no_enviados(estudiante):
    actividad = crear_actividad(estudiante)
    crear_recordatorio(actividad, 1, enviado=True)
    crear_recordatorio(actividad, 2)

    RecordatorioService().cancelar_recordatorios(actividad.id)

    assert Recordatorio.objects.count() == 1
    assert Recordatorio.objects.get().enviado is True


# ------------------------------- API -------------------------------


def test_recordatorios_exigen_sesion(cliente):
    assert cliente.get("/api/recordatorios/").status_code == 401


def test_listar_y_filtrar_pendientes(cliente_estudiante, estudiante, otro_estudiante):
    actividad = crear_actividad(estudiante)
    ajena = crear_actividad(otro_estudiante)
    crear_recordatorio(actividad, -2, mensaje="ya toca")
    crear_recordatorio(actividad, 5, mensaje="futuro")
    crear_recordatorio(actividad, -1, mensaje="leído", leido=True)
    crear_recordatorio(ajena, -1, mensaje="de otro")

    todos = cliente_estudiante.get("/api/recordatorios/")
    pendientes = cliente_estudiante.get("/api/recordatorios/?pendientes=1")

    assert len(todos.data) == 3
    assert [r["mensaje"] for r in pendientes.data] == ["ya toca"]
    assert pendientes.data[0]["actividad_titulo"] == "Examen parcial"


def test_marcar_leido(cliente_estudiante, estudiante):
    recordatorio = crear_recordatorio(crear_actividad(estudiante), -1)

    respuesta = cliente_estudiante.post(f"/api/recordatorios/{recordatorio.id}/leido/")

    assert respuesta.status_code == 200
    assert respuesta.data["leido"] is True


def test_no_se_marca_el_recordatorio_de_otro(cliente_otro, estudiante):
    recordatorio = crear_recordatorio(crear_actividad(estudiante), -1)

    respuesta = cliente_otro.post(f"/api/recordatorios/{recordatorio.id}/leido/")

    assert respuesta.status_code == 404
    recordatorio.refresh_from_db()
    assert recordatorio.leido is False


def test_leer_todos_solo_marca_los_que_ya_tocan(cliente_estudiante, estudiante):
    actividad = crear_actividad(estudiante)
    crear_recordatorio(actividad, -3)
    crear_recordatorio(actividad, -1)
    futuro = crear_recordatorio(actividad, 4)

    respuesta = cliente_estudiante.post("/api/recordatorios/leer-todos/")

    assert respuesta.data == {"marcados": 2}
    futuro.refresh_from_db()
    assert futuro.leido is False


# ------------------------------- Dispositivos -------------------------------


def test_registrar_dispositivo_y_repetirlo(cliente_estudiante):
    primero = cliente_estudiante.post("/api/dispositivos/", {"token": "abc123"}, format="json")
    repetido = cliente_estudiante.post("/api/dispositivos/", {"token": "abc123"}, format="json")

    assert primero.status_code == 201
    assert repetido.status_code == 200
    assert DispositivoFCM.objects.count() == 1


def test_el_token_pasa_al_ultimo_usuario_que_lo_registra(
    cliente_estudiante, cliente_otro, otro_estudiante
):
    cliente_estudiante.post("/api/dispositivos/", {"token": "abc123"}, format="json")
    cliente_otro.post("/api/dispositivos/", {"token": "abc123"}, format="json")

    assert DispositivoFCM.objects.get().usuario == otro_estudiante


def test_registrar_dispositivo_exige_token_y_plataforma_valida(cliente_estudiante):
    sin_token = cliente_estudiante.post("/api/dispositivos/", {}, format="json")
    plataforma = cliente_estudiante.post(
        "/api/dispositivos/", {"token": "x", "plataforma": "nokia"}, format="json"
    )

    assert sin_token.status_code == 400
    assert plataforma.status_code == 400


def test_quitar_dispositivo(cliente_estudiante):
    cliente_estudiante.post("/api/dispositivos/", {"token": "abc123"}, format="json")

    respuesta = cliente_estudiante.delete("/api/dispositivos/", {"token": "abc123"}, format="json")

    assert respuesta.status_code == 204
    assert DispositivoFCM.objects.count() == 0


def test_quitar_dispositivo_exige_token(cliente_estudiante):
    respuesta = cliente_estudiante.delete("/api/dispositivos/", {}, format="json")

    assert respuesta.status_code == 400


# ------------------------------- Envío push -------------------------------


def test_enviar_pendientes_marca_como_enviado(estudiante):
    actividad = crear_actividad(estudiante)
    recordatorio = crear_recordatorio(actividad, -1)
    DispositivoFCM.objects.create(usuario=estudiante, token="tok-1")
    notificador = NotificadorFalso()

    enviados = enviar_pendientes(notificador)

    assert enviados == 1
    recordatorio.refresh_from_db()
    assert recordatorio.enviado is True
    assert notificador.envios[0][0] == ["tok-1"]
    assert notificador.envios[0][2]["actividad_id"] == str(actividad.id)
    # Una segunda pasada no vuelve a enviarlo.
    assert enviar_pendientes(notificador) == 0


def test_no_envia_los_que_aun_no_tocan_ni_los_de_actividades_completadas(estudiante):
    futura = crear_actividad(estudiante)
    completada = crear_actividad(estudiante, completada=True)
    crear_recordatorio(futura, 3)
    crear_recordatorio(completada, -1)
    DispositivoFCM.objects.create(usuario=estudiante, token="tok-1")
    notificador = NotificadorFalso()

    assert enviar_pendientes(notificador) == 0
    assert notificador.envios == []


def test_sin_dispositivo_el_recordatorio_queda_pendiente(estudiante):
    recordatorio = crear_recordatorio(crear_actividad(estudiante), -1)

    assert enviar_pendientes(NotificadorFalso()) == 0
    recordatorio.refresh_from_db()
    assert recordatorio.enviado is False


def test_los_tokens_invalidos_se_eliminan(estudiante):
    recordatorio = crear_recordatorio(crear_actividad(estudiante), -1)
    DispositivoFCM.objects.create(usuario=estudiante, token="tok-muerto")
    notificador = NotificadorFalso(entregados=0, invalidos=["tok-muerto"])

    assert enviar_pendientes(notificador) == 0

    assert DispositivoFCM.objects.count() == 0
    recordatorio.refresh_from_db()
    assert recordatorio.enviado is False


def test_un_error_del_notificador_no_detiene_el_proceso(estudiante):
    class Roto:
        def enviar(self, **kwargs):
            raise RuntimeError("sin conexión")

    recordatorio = crear_recordatorio(crear_actividad(estudiante), -1)
    DispositivoFCM.objects.create(usuario=estudiante, token="tok-1")

    assert enviar_pendientes(Roto()) == 0
    recordatorio.refresh_from_db()
    assert recordatorio.enviado is False


def test_comando_enviar_recordatorios_en_modo_simulado(estudiante):
    crear_recordatorio(crear_actividad(estudiante), -1)
    DispositivoFCM.objects.create(usuario=estudiante, token="tok-1234567890")
    salida = StringIO()

    call_command("enviar_recordatorios", "--simular", stdout=salida)

    assert "Recordatorios enviados: 1" in salida.getvalue()
