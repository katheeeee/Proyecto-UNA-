from datetime import time

import pytest
from django.utils import timezone

from horario.models import BloqueHorario

pytestmark = pytest.mark.django_db

CLASE = {
    "curso": "Ingeniería de Software",
    "aula": "Aula 12",
    "docente": "Ing. Ingaluque",
    "dia": "Lunes",
    "hora_inicio": "07:00",
    "hora_fin": "08:40",
}


def test_horario_exige_sesion(cliente):
    assert cliente.get("/api/horario/").status_code == 401


def test_crear_clase(cliente_estudiante, estudiante):
    respuesta = cliente_estudiante.post("/api/horario/", CLASE, format="json")

    assert respuesta.status_code == 201
    assert respuesta.data["dia"] == "Lunes"
    assert respuesta.data["hora_inicio"] == "07:00:00"
    assert BloqueHorario.objects.get().usuario == estudiante


def test_el_dia_se_acepta_sin_tilde_y_como_numero(cliente_estudiante):
    sin_tilde = cliente_estudiante.post(
        "/api/horario/", dict(CLASE, dia="miercoles"), format="json"
    )
    numero = cliente_estudiante.post(
        "/api/horario/", dict(CLASE, dia=5, curso="Redes"), format="json"
    )

    assert sin_tilde.status_code == 201
    assert sin_tilde.data["dia"] == "Miércoles"
    assert numero.status_code == 201
    assert numero.data["dia"] == "Viernes"


def test_rechaza_dia_invalido(cliente_estudiante):
    for dia in ("Funday", 0, 8, True):
        respuesta = cliente_estudiante.post(
            "/api/horario/", dict(CLASE, dia=dia), format="json"
        )
        assert respuesta.status_code == 400, dia


def test_rechaza_hora_fin_anterior_o_igual_al_inicio(cliente_estudiante):
    respuesta = cliente_estudiante.post(
        "/api/horario/", dict(CLASE, hora_fin="07:00"), format="json"
    )

    assert respuesta.status_code == 400
    assert "hora_fin" in respuesta.data


def test_rechaza_clases_que_se_cruzan_el_mismo_dia(cliente_estudiante):
    cliente_estudiante.post("/api/horario/", CLASE, format="json")

    respuesta = cliente_estudiante.post(
        "/api/horario/",
        dict(CLASE, curso="Redes", hora_inicio="08:00", hora_fin="09:00"),
        format="json",
    )

    assert respuesta.status_code == 400
    assert BloqueHorario.objects.count() == 1


def test_permite_clases_consecutivas_y_en_otro_dia(cliente_estudiante):
    cliente_estudiante.post("/api/horario/", CLASE, format="json")

    consecutiva = cliente_estudiante.post(
        "/api/horario/",
        dict(CLASE, curso="Redes", hora_inicio="08:40", hora_fin="10:20"),
        format="json",
    )
    otro_dia = cliente_estudiante.post(
        "/api/horario/", dict(CLASE, curso="Bases de datos", dia="Martes"), format="json"
    )

    assert consecutiva.status_code == 201
    assert otro_dia.status_code == 201


def test_dos_estudiantes_pueden_tener_la_misma_hora(cliente_estudiante, cliente_otro):
    assert cliente_estudiante.post("/api/horario/", CLASE, format="json").status_code == 201
    assert cliente_otro.post("/api/horario/", CLASE, format="json").status_code == 201


def test_cada_estudiante_ve_solo_su_horario(cliente_estudiante, cliente_otro):
    cliente_estudiante.post("/api/horario/", CLASE, format="json")

    assert len(cliente_estudiante.get("/api/horario/").data) == 1
    assert cliente_otro.get("/api/horario/").data == []


def test_no_se_puede_tocar_el_horario_de_otro(cliente_estudiante, cliente_otro):
    creada = cliente_estudiante.post("/api/horario/", CLASE, format="json").data

    assert cliente_otro.get(f"/api/horario/{creada['id']}/").status_code == 404
    assert cliente_otro.patch(
        f"/api/horario/{creada['id']}/", {"aula": "X"}, format="json"
    ).status_code == 404
    assert cliente_otro.delete(f"/api/horario/{creada['id']}/").status_code == 404
    assert BloqueHorario.objects.count() == 1


def test_editar_y_borrar_una_clase(cliente_estudiante):
    creada = cliente_estudiante.post("/api/horario/", CLASE, format="json").data

    editada = cliente_estudiante.patch(
        f"/api/horario/{creada['id']}/", {"aula": "Laboratorio 3"}, format="json"
    )
    borrada = cliente_estudiante.delete(f"/api/horario/{creada['id']}/")

    assert editada.status_code == 200
    assert editada.data["aula"] == "Laboratorio 3"
    assert borrada.status_code == 204
    assert BloqueHorario.objects.count() == 0


def test_editar_una_clase_no_choca_consigo_misma(cliente_estudiante):
    creada = cliente_estudiante.post("/api/horario/", CLASE, format="json").data

    respuesta = cliente_estudiante.patch(
        f"/api/horario/{creada['id']}/", {"hora_fin": "09:00"}, format="json"
    )

    assert respuesta.status_code == 200


def test_filtrar_por_dia(cliente_estudiante):
    cliente_estudiante.post("/api/horario/", CLASE, format="json")
    cliente_estudiante.post(
        "/api/horario/", dict(CLASE, curso="Redes", dia="Martes"), format="json"
    )

    respuesta = cliente_estudiante.get("/api/horario/?dia=Martes")

    assert [c["curso"] for c in respuesta.data] == ["Redes"]


def test_filtrar_clases_de_hoy(cliente_estudiante, estudiante):
    hoy = timezone.localdate().isoweekday()
    otro = hoy % 7 + 1
    BloqueHorario.objects.create(
        usuario=estudiante, curso="Hoy", dia=hoy,
        hora_inicio=time(8, 0), hora_fin=time(9, 0),
    )
    BloqueHorario.objects.create(
        usuario=estudiante, curso="Otro día", dia=otro,
        hora_inicio=time(8, 0), hora_fin=time(9, 0),
    )

    respuesta = cliente_estudiante.get("/api/horario/?hoy=1")

    assert [c["curso"] for c in respuesta.data] == ["Hoy"]
