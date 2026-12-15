from datetime import timedelta

import pytest
from django.utils import timezone

from actividades.models import Actividad
from recordatorios.models import Recordatorio

pytestmark = pytest.mark.django_db


def cuerpo(**cambios):
    datos = {
        "titulo": "Informe de laboratorio 3",
        "curso": "Ingeniería de Software",
        "tipo": "tarea",
        "fecha_entrega": (timezone.now() + timedelta(days=5)).isoformat(),
        "descripcion": "Entregar en el Aula Virtual.",
    }
    datos.update(cambios)
    return datos


def crear(estudiante, **cambios):
    datos = {
        "estudiante": estudiante,
        "titulo": "Tarea",
        "curso": "Redes",
        "tipo": "tarea",
        "fecha_entrega": timezone.now() + timedelta(days=5),
    }
    datos.update(cambios)
    return Actividad.objects.create(**datos)


def test_actividades_exigen_sesion(cliente):
    assert cliente.get("/api/actividades/").status_code == 401
    assert cliente.post("/api/actividades/", cuerpo(), format="json").status_code == 401


def test_registrar_tarea_programa_dos_recordatorios(cliente_estudiante, estudiante):
    respuesta = cliente_estudiante.post("/api/actividades/", cuerpo(), format="json")

    assert respuesta.status_code == 201
    assert respuesta.data["recordatorios_programados"] is True
    assert respuesta.data["actividad"]["completada"] is False
    actividad = Actividad.objects.get()
    assert actividad.estudiante == estudiante
    assert Recordatorio.objects.filter(actividad=actividad).count() == 2


def test_evaluacion_programa_tres_y_actividad_uno(cliente_estudiante):
    cliente_estudiante.post("/api/actividades/", cuerpo(tipo="evaluacion"), format="json")
    cliente_estudiante.post(
        "/api/actividades/", cuerpo(tipo="actividad", titulo="Proyecto"), format="json"
    )

    por_tipo = {
        a.tipo: a.recordatorios.count() for a in Actividad.objects.all()
    }
    assert por_tipo == {"evaluacion": 3, "actividad": 1}


def test_no_se_programan_recordatorios_en_el_pasado(cliente_estudiante):
    en_tres_horas = (timezone.now() + timedelta(hours=3)).isoformat()

    cliente_estudiante.post(
        "/api/actividades/", cuerpo(fecha_entrega=en_tres_horas), format="json"
    )

    # Tarea: "mañana" ya pasó, solo queda "en 2 horas".
    assert Recordatorio.objects.count() == 1


def test_registrar_rechaza_fecha_pasada(cliente_estudiante):
    ayer = (timezone.now() - timedelta(days=1)).isoformat()

    respuesta = cliente_estudiante.post(
        "/api/actividades/", cuerpo(fecha_entrega=ayer), format="json"
    )

    assert respuesta.status_code == 400
    assert "fecha_entrega" in respuesta.data
    assert Actividad.objects.count() == 0


def test_registrar_rechaza_tipo_invalido_y_titulo_vacio(cliente_estudiante):
    tipo = cliente_estudiante.post("/api/actividades/", cuerpo(tipo="examen"), format="json")
    titulo = cliente_estudiante.post("/api/actividades/", cuerpo(titulo=""), format="json")

    assert tipo.status_code == 400
    assert "tipo" in tipo.data
    assert titulo.status_code == 400
    assert "titulo" in titulo.data


def test_el_estudiante_se_toma_del_token_y_no_del_cuerpo(
    cliente_estudiante, estudiante, otro_estudiante
):
    cliente_estudiante.post(
        "/api/actividades/", cuerpo(estudiante=otro_estudiante.id), format="json"
    )

    assert Actividad.objects.get().estudiante == estudiante


def test_cada_estudiante_ve_solo_sus_actividades(
    cliente_estudiante, cliente_otro, estudiante, otro_estudiante
):
    crear(estudiante, titulo="Mía")
    crear(otro_estudiante, titulo="Ajena")

    titulos = [a["titulo"] for a in cliente_estudiante.get("/api/actividades/").data]

    assert titulos == ["Mía"]


def test_listado_ordenado_por_fecha_y_con_filtros(cliente_estudiante, estudiante):
    ahora = timezone.now()
    crear(estudiante, titulo="Lejana", fecha_entrega=ahora + timedelta(days=20))
    crear(estudiante, titulo="Cercana", fecha_entrega=ahora + timedelta(days=2), tipo="evaluacion")
    crear(estudiante, titulo="Hecha", fecha_entrega=ahora + timedelta(days=3), completada=True)

    todas = cliente_estudiante.get("/api/actividades/")
    pendientes = cliente_estudiante.get("/api/actividades/?pendientes=1")
    evaluaciones = cliente_estudiante.get("/api/actividades/?tipo=evaluacion")
    proximas = cliente_estudiante.get("/api/actividades/?proximos=7")

    assert [a["titulo"] for a in todas.data] == ["Cercana", "Hecha", "Lejana"]
    assert [a["titulo"] for a in pendientes.data] == ["Cercana", "Lejana"]
    assert [a["titulo"] for a in evaluaciones.data] == ["Cercana"]
    assert [a["titulo"] for a in proximas.data] == ["Cercana", "Hecha"]


def test_ver_editar_y_borrar_una_actividad(cliente_estudiante, estudiante):
    actividad = crear(estudiante)

    ver = cliente_estudiante.get(f"/api/actividades/{actividad.id}/")
    editar = cliente_estudiante.patch(
        f"/api/actividades/{actividad.id}/", {"titulo": "Nuevo título"}, format="json"
    )
    borrar = cliente_estudiante.delete(f"/api/actividades/{actividad.id}/")

    assert ver.status_code == 200
    assert editar.status_code == 200
    assert editar.data["titulo"] == "Nuevo título"
    assert borrar.status_code == 204
    assert Actividad.objects.count() == 0


def test_no_se_puede_tocar_la_actividad_de_otro(cliente_otro, estudiante):
    actividad = crear(estudiante)

    assert cliente_otro.get(f"/api/actividades/{actividad.id}/").status_code == 404
    assert cliente_otro.patch(
        f"/api/actividades/{actividad.id}/", {"titulo": "X"}, format="json"
    ).status_code == 404
    assert cliente_otro.delete(f"/api/actividades/{actividad.id}/").status_code == 404
    assert Actividad.objects.count() == 1


def test_editar_rechaza_fecha_pasada(cliente_estudiante, estudiante):
    actividad = crear(estudiante)
    ayer = (timezone.now() - timedelta(days=1)).isoformat()

    respuesta = cliente_estudiante.patch(
        f"/api/actividades/{actividad.id}/", {"fecha_entrega": ayer}, format="json"
    )

    assert respuesta.status_code == 400


def test_marcar_completada_cancela_los_recordatorios(cliente_estudiante):
    creada = cliente_estudiante.post("/api/actividades/", cuerpo(), format="json").data
    actividad_id = creada["actividad"]["id"]
    assert Recordatorio.objects.filter(actividad_id=actividad_id).count() == 2

    respuesta = cliente_estudiante.patch(
        f"/api/actividades/{actividad_id}/", {"completada": True}, format="json"
    )

    assert respuesta.status_code == 200
    assert respuesta.data["completada"] is True
    assert Recordatorio.objects.filter(actividad_id=actividad_id).count() == 0


def test_cambiar_la_fecha_reprograma_los_recordatorios(cliente_estudiante):
    creada = cliente_estudiante.post("/api/actividades/", cuerpo(), format="json").data
    actividad_id = creada["actividad"]["id"]
    en_tres_horas = (timezone.now() + timedelta(hours=3)).isoformat()

    cliente_estudiante.patch(
        f"/api/actividades/{actividad_id}/",
        {"fecha_entrega": en_tres_horas},
        format="json",
    )

    assert Recordatorio.objects.filter(actividad_id=actividad_id).count() == 1


def test_borrar_la_actividad_borra_sus_recordatorios(cliente_estudiante):
    creada = cliente_estudiante.post("/api/actividades/", cuerpo(), format="json").data

    cliente_estudiante.delete(f"/api/actividades/{creada['actividad']['id']}/")

    assert Recordatorio.objects.count() == 0
