import pytest
from django.contrib.auth import get_user_model
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from cuentas.models import Perfil
from medico.models import Especialidad, HorarioAtencion, ServicioMedico
from social.models import HorarioAtencionSocial, ServicioSocial
from transporte.models import DestinoInterprovincial

User = get_user_model()
pytestmark = pytest.mark.django_db


def crear_encargado(correo, rol):
    usuario = User.objects.create_user(
        username=correo,
        email=correo,
        password="clave12345",
    )
    Perfil.objects.create(
        usuario=usuario,
        nombre_completo=correo,
        rol=rol,
    )
    return usuario


def cliente_de(usuario):
    token, _ = Token.objects.get_or_create(user=usuario)
    cliente = APIClient()
    cliente.credentials(HTTP_AUTHORIZATION=f"Bearer {token.key}")
    return cliente


@pytest.fixture
def servicio_medico(db):
    return ServicioMedico.objects.create(
        nombre="Servicio médico UNA",
        ubicacion="Campus universitario",
        correo="medico@unap.edu.pe",
        telefono="051-123456",
    )


@pytest.fixture
def servicio_social(db):
    return ServicioSocial.objects.create(
        nombre="Servicio social UNA",
        descripcion="Orientación y bienestar",
        ubicacion="Campus universitario",
        correo="social@unap.edu.pe",
        telefono="051-654321",
    )


def test_encargado_de_transporte_crea_edita_y_elimina_destinos():
    cliente = cliente_de(crear_encargado("transporte@est.unap.edu.pe", "transporte"))

    creado = cliente.post(
        "/api/transporte/interprovincial/",
        {
            "provincia": "Juliaca",
            "punto_salida": "Puerta principal",
            "horarios": "07:00 y 17:00",
            "descripcion": "Ruta diaria",
            "orden": 2,
        },
        format="json",
    )

    assert creado.status_code == 201
    destino_id = creado.data["id"]

    editado = cliente.patch(
        f"/api/transporte/interprovincial/{destino_id}/",
        {"activo": False},
        format="json",
    )

    assert editado.status_code == 200
    assert editado.data["activo"] is False

    borrado = cliente.delete(f"/api/transporte/interprovincial/{destino_id}/")

    assert borrado.status_code == 204
    assert DestinoInterprovincial.objects.count() == 0


def test_encargado_de_otra_area_no_gestiona_transporte():
    cliente = cliente_de(crear_encargado("comedor@est.unap.edu.pe", "comedor"))

    respuesta = cliente.post(
        "/api/transporte/interprovincial/",
        {"provincia": "Lampa"},
        format="json",
    )

    assert respuesta.status_code == 403


def test_visitante_no_ve_destinos_inactivos_pero_el_encargado_si():
    DestinoInterprovincial.objects.create(provincia="Puno", activo=True)
    inactivo = DestinoInterprovincial.objects.create(provincia="Lampa", activo=False)
    cliente = cliente_de(crear_encargado("transporte@est.unap.edu.pe", "transporte"))

    publico = cliente.get("/api/transporte/interprovincial/")
    con_todos = cliente.get("/api/transporte/interprovincial/?todos=1")

    assert publico.status_code == 200
    assert [d["provincia"] for d in publico.data["destinos"]] == ["Puno"]
    assert inactivo.provincia in [d["provincia"] for d in con_todos.data["destinos"]]


def test_encargado_de_medico_actualiza_servicio_y_horarios(servicio_medico):
    cliente = cliente_de(crear_encargado("medico@est.unap.edu.pe", "medico"))

    servicio = cliente.patch(
        "/api/medico/servicio/",
        {"telefono": "051-999888", "ubicacion": "Pabellón B"},
        format="json",
    )
    assert servicio.status_code == 200
    assert servicio.data["telefono"] == "051-999888"

    especialidad = cliente.post(
        "/api/medico/especialidades/",
        {"nombre": "Odontología", "icono": "dentistry", "orden": 1},
        format="json",
    )
    assert especialidad.status_code == 201

    horario = cliente.post(
        "/api/medico/horarios/",
        {
            "dia_semana": 1,
            "hora_inicio": "08:00",
            "hora_fin": "12:00",
            "especialidad": especialidad.data["id"],
        },
        format="json",
    )
    assert horario.status_code == 201
    assert horario.data["dia_nombre"] == "Lunes"
    assert horario.data["especialidad"] == especialidad.data["id"]

    borrado = cliente.delete(f"/api/medico/horarios/{horario.data['id']}/")

    assert borrado.status_code == 204
    assert HorarioAtencion.objects.count() == 0
    assert Especialidad.objects.count() == 1


def test_encargado_de_avisos_no_gestiona_medico(servicio_medico):
    cliente = cliente_de(crear_encargado("avisos@est.unap.edu.pe", "avisos"))

    respuesta = cliente.post(
        "/api/medico/especialidades/",
        {"nombre": "Psicología"},
        format="json",
    )

    assert respuesta.status_code == 403


def test_encargado_de_social_actualiza_servicio_y_horarios(servicio_social):
    cliente = cliente_de(crear_encargado("social@est.unap.edu.pe", "social"))

    servicio = cliente.patch(
        "/api/social/servicio/",
        {"descripcion": "Atención a estudiantes"},
        format="json",
    )
    assert servicio.status_code == 200
    assert servicio.data["descripcion"] == "Atención a estudiantes"

    horario = cliente.post(
        "/api/social/horarios/",
        {"dia_semana": 3, "hora_inicio": "09:30", "hora_fin": "13:00"},
        format="json",
    )
    assert horario.status_code == 201
    assert horario.data["dia_nombre"] == "Miércoles"

    borrado = cliente.delete(f"/api/social/horarios/{horario.data['id']}/")

    assert borrado.status_code == 204
    assert HorarioAtencionSocial.objects.count() == 0


def test_encargado_de_transporte_no_gestiona_social(servicio_social):
    cliente = cliente_de(crear_encargado("transporte@est.unap.edu.pe", "transporte"))

    respuesta = cliente.patch(
        "/api/social/servicio/",
        {"telefono": "051-000000"},
        format="json",
    )

    assert respuesta.status_code == 403


def test_superadmin_gestiona_los_tres_modulos(servicio_medico, servicio_social):
    admin = User.objects.create_user(
        username="admin@est.unap.edu.pe",
        email="admin@est.unap.edu.pe",
        password="clave12345",
        is_staff=True,
        is_superuser=True,
    )
    Perfil.objects.create(
        usuario=admin,
        nombre_completo="Administrador",
        rol="superadmin",
    )
    cliente = cliente_de(admin)

    transporte = cliente.post(
        "/api/transporte/interprovincial/",
        {"provincia": "Azángaro"},
        format="json",
    )
    especialidad = cliente.post(
        "/api/medico/especialidades/",
        {"nombre": "Medicina general"},
        format="json",
    )
    horario = cliente.post(
        "/api/social/horarios/",
        {"dia_semana": 5, "hora_inicio": "08:00", "hora_fin": "10:00"},
        format="json",
    )

    assert transporte.status_code == 201
    assert especialidad.status_code == 201
    assert horario.status_code == 201
