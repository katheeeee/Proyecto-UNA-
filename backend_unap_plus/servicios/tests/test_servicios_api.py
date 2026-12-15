"""Pruebas de la API de servicios. Incluyen las de la práctica de evolución:
PC1/PC2 (cambio) y RG1/RG2/RG3 (regresión)."""
import io

import pytest
from django.core.management import call_command

from servicios.models import Servicio
from servicios.services import ServicioService

pytestmark = pytest.mark.django_db


# ---------------------- Lista pública (RG1, RF05) ----------------------


def test_RG1_lista_publica_solo_muestra_servicios_activos(
    cliente, servicio_activo, servicio_inactivo
):
    respuesta = cliente.get("/api/servicios/")

    assert respuesta.status_code == 200
    assert [s["nombre"] for s in respuesta.data] == ["Comedor universitario"]


def test_la_lista_incluye_la_fecha_de_ultima_actualizacion(cliente, servicio_activo):
    respuesta = cliente.get("/api/servicios/")

    assert respuesta.data[0]["fecha_actualizacion"]


def test_filtrar_la_lista_por_categoria(cliente, servicio_activo):
    Servicio.objects.create(
        nombre="Servicio médico", descripcion="Atención", categoria="medico"
    )

    respuesta = cliente.get("/api/servicios/?categoria=medico")

    assert [s["nombre"] for s in respuesta.data] == ["Servicio médico"]


def test_el_administrador_ve_los_inactivos_con_todos(
    cliente_admin, servicio_activo, servicio_inactivo
):
    respuesta = cliente_admin.get("/api/servicios/?todos=1")

    assert len(respuesta.data) == 2


def test_un_estudiante_no_ve_los_inactivos_aunque_pida_todos(
    cliente_estudiante, servicio_activo, servicio_inactivo
):
    respuesta = cliente_estudiante.get("/api/servicios/?todos=1")

    assert len(respuesta.data) == 1


# ---------------------- Detalle (PC1, PC2) ----------------------


def test_detalle_de_un_servicio_activo_es_publico(cliente, servicio_activo):
    respuesta = cliente.get(f"/api/servicios/{servicio_activo.id}/")

    assert respuesta.status_code == 200
    assert respuesta.data["nombre"] == "Comedor universitario"


def test_PC1_detalle_de_servicio_inactivo_sin_token_responde_404(
    cliente, servicio_inactivo
):
    assert cliente.get(f"/api/servicios/{servicio_inactivo.id}/").status_code == 404


def test_PC1_detalle_de_servicio_inactivo_con_token_de_estudiante_responde_404(
    cliente_estudiante, servicio_inactivo
):
    respuesta = cliente_estudiante.get(f"/api/servicios/{servicio_inactivo.id}/")

    assert respuesta.status_code == 404


def test_PC2_el_administrador_ve_el_detalle_de_un_servicio_inactivo(
    cliente_admin, servicio_inactivo
):
    respuesta = cliente_admin.get(f"/api/servicios/{servicio_inactivo.id}/")

    assert respuesta.status_code == 200
    assert respuesta.data["estado"] is False


def test_detalle_de_servicio_inexistente_responde_404(cliente):
    assert cliente.get("/api/servicios/9999/").status_code == 404


# ---------------------- Edición (RG2, RG3, RF07) ----------------------


def test_RG2_estudiante_no_puede_modificar_un_servicio(cliente_estudiante, servicio_activo):
    respuesta = cliente_estudiante.patch(
        f"/api/servicios/{servicio_activo.id}/", {"estado": False}, format="json"
    )

    assert respuesta.status_code == 403
    servicio_activo.refresh_from_db()
    assert servicio_activo.estado is True


def test_sin_token_tampoco_se_puede_modificar(cliente, servicio_activo):
    respuesta = cliente.patch(
        f"/api/servicios/{servicio_activo.id}/", {"estado": False}, format="json"
    )

    assert respuesta.status_code == 401


def test_RG3_el_administrador_reactiva_un_servicio_inactivo(
    cliente_admin, servicio_inactivo
):
    respuesta = cliente_admin.patch(
        f"/api/servicios/{servicio_inactivo.id}/", {"estado": True}, format="json"
    )

    assert respuesta.status_code == 200
    assert respuesta.data["estado"] is True
    servicio_inactivo.refresh_from_db()
    assert servicio_inactivo.estado is True


def test_el_administrador_actualiza_la_descripcion_y_cambia_la_fecha(
    cliente_admin, servicio_activo
):
    antes = servicio_activo.fecha_actualizacion

    respuesta = cliente_admin.patch(
        f"/api/servicios/{servicio_activo.id}/",
        {"descripcion": "Menú: lentejas"},
        format="json",
    )

    assert respuesta.status_code == 200
    servicio_activo.refresh_from_db()
    assert servicio_activo.descripcion == "Menú: lentejas"
    assert servicio_activo.fecha_actualizacion >= antes


def test_no_hay_borrado_de_servicios_por_la_api(cliente_admin, servicio_activo):
    respuesta = cliente_admin.delete(f"/api/servicios/{servicio_activo.id}/")

    assert respuesta.status_code == 405
    assert Servicio.objects.count() == 1


# ---------------------- Alta de servicios (RF07) ----------------------

NUEVO = {
    "nombre": "Biblioteca",
    "descripcion": "Horario de atención",
    "categoria": "avisos",
}


def test_el_administrador_crea_un_servicio(cliente_admin):
    respuesta = cliente_admin.post("/api/servicios/", NUEVO, format="json")

    assert respuesta.status_code == 201
    assert respuesta.data["estado"] is True


def test_el_estudiante_no_puede_crear_servicios(cliente_estudiante):
    assert cliente_estudiante.post("/api/servicios/", NUEVO, format="json").status_code == 403
    assert Servicio.objects.count() == 0


def test_no_se_permiten_dos_servicios_con_el_mismo_nombre(cliente_admin, servicio_activo):
    respuesta = cliente_admin.post(
        "/api/servicios/",
        dict(NUEVO, nombre="Comedor universitario"),
        format="json",
    )

    assert respuesta.status_code == 400


def test_categoria_invalida_se_rechaza(cliente_admin):
    respuesta = cliente_admin.post(
        "/api/servicios/", dict(NUEVO, categoria="piscina"), format="json"
    )

    assert respuesta.status_code == 400


# ---------------------- ServicioService ----------------------


def test_verificar_servicio_activo_por_id_y_por_nombre(servicio_activo):
    assert ServicioService.verificar_servicio_activo(servicio_activo.id) == servicio_activo
    assert ServicioService.verificar_servicio_activo(str(servicio_activo.id)) == servicio_activo
    assert (
        ServicioService.verificar_servicio_activo("  COMEDOR universitario ")
        == servicio_activo
    )


def test_verificar_servicio_devuelve_none_si_no_corresponde(servicio_activo, servicio_inactivo):
    assert ServicioService.verificar_servicio_activo(servicio_inactivo.id) is None
    assert ServicioService.verificar_servicio_activo("Transporte universitario") is None
    assert ServicioService.verificar_servicio_activo(9999) is None
    assert ServicioService.verificar_servicio_activo("") is None
    assert ServicioService.verificar_servicio_activo(None) is None
    assert ServicioService.verificar_servicio_activo(True) is None


# ---------------------- Comando de servicios piloto ----------------------


def test_comando_carga_los_servicios_piloto_sin_pisar_los_editados():
    call_command("cargar_servicios_piloto", stdout=io.StringIO())
    assert Servicio.objects.count() == 4

    editado = Servicio.objects.get(categoria="comedor")
    editado.descripcion = "Menú real del día"
    editado.save()

    call_command("cargar_servicios_piloto", stdout=io.StringIO())

    assert Servicio.objects.count() == 4
    editado.refresh_from_db()
    assert editado.descripcion == "Menú real del día"
