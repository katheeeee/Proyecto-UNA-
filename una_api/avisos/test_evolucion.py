"""Practica de evolucion: prueba del cambio y pruebas de regresion."""
import pytest
from rest_framework.test import APIClient

from avisos.models import Aviso
from servicios.models import Servicio

MENSAJE = "La ruta 2 no tendra servicio hoy por mantenimiento."


@pytest.fixture
def servicios(db):
    Servicio.objects.create(nombre="transporte", activo=True)
    Servicio.objects.create(nombre="servicio medico", activo=False)


def registrar(datos):
    return APIClient().post("/api/avisos/", datos, format="json")


# PRUEBA DEL CAMBIO: el error indica exactamente que campos faltan
def test_cambio_error_indica_los_campos_que_faltan(servicios):
    r = registrar({"titulo": "Solo titulo"})
    assert r.status_code == 400
    assert r.data["error"] == "Faltan o no son validos los campos: mensaje, servicio."
    assert "titulo" not in r.data["error"]
    assert Aviso.objects.count() == 0


# REGRESION 1: registrar un aviso con datos correctos sigue funcionando
def test_regresion_registro_correcto(servicios):
    r = registrar({"titulo": "Suspension de ruta 2", "mensaje": MENSAJE, "servicio": "transporte"})
    assert r.status_code == 201
    assert r.data["mensaje"] == "Aviso registrado correctamente."
    assert Aviso.objects.count() == 1


# REGRESION 2: el rechazo por servicio inactivo sigue igual
def test_regresion_rechazo_servicio_inactivo(servicios):
    r = registrar({"titulo": "Horario", "mensaje": MENSAJE, "servicio": "servicio medico"})
    assert r.status_code == 400
    assert r.data["error"] == "El servicio no existe o no esta activo."
    assert Aviso.objects.count() == 0


# REGRESION 3: la consulta de avisos sigue funcionando
def test_regresion_listar_avisos(servicios):
    registrar({"titulo": "Aviso uno", "mensaje": MENSAJE, "servicio": "transporte"})
    r = APIClient().get("/api/avisos/")
    assert r.status_code == 200
    assert [a["titulo"] for a in r.data] == ["Aviso uno"]
