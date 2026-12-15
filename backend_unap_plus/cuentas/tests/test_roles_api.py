import pytest
from django.contrib.auth import get_user_model
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from cuentas.models import Perfil
from servicios.models import Servicio

User = get_user_model()
pytestmark = pytest.mark.django_db


def crear_encargado(correo, rol, nombre=None):
    usuario = User.objects.create_user(
        username=correo,
        email=correo,
        password="clave12345",
        first_name=nombre or correo,
    )
    Perfil.objects.create(
        usuario=usuario,
        nombre_completo=nombre or correo,
        rol=rol,
    )
    return usuario


def cliente_de(usuario):
    token, _ = Token.objects.get_or_create(user=usuario)
    cliente = APIClient()
    cliente.credentials(HTTP_AUTHORIZATION=f"Bearer {token.key}")
    return cliente


@pytest.fixture
def superadmin(db):
    usuario = User.objects.create_user(
        username="admin@est.unap.edu.pe",
        email="admin@est.unap.edu.pe",
        password="clave12345",
        is_staff=True,
        is_superuser=True,
    )
    Perfil.objects.create(
        usuario=usuario,
        nombre_completo="Administrador",
        rol="superadmin",
    )
    return usuario


@pytest.fixture
def servicio_activo(db):
    return Servicio.objects.create(
        nombre="Comedor universitario",
        descripcion="Menú del día",
        categoria="comedor",
        estado=True,
    )


def test_login_devuelve_rol_y_modulos_del_encargado(cliente):
    crear_encargado("avisos@est.unap.edu.pe", "avisos", "Encargado de Avisos")

    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "avisos@est.unap.edu.pe", "contrasena": "clave12345"},
        format="json",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["usuario"]["rol"] == "avisos"
    assert respuesta.data["usuario"]["modulos"] == ["avisos"]


def test_encargado_de_avisos_publica_un_aviso(servicio_activo):
    cliente = cliente_de(crear_encargado("avisos@est.unap.edu.pe", "avisos"))

    respuesta = cliente.post(
        "/api/avisos/",
        {
            "titulo": "Feria",
            "mensaje": "Feria de ciencias.",
            "servicio": servicio_activo.id,
        },
        format="json",
    )

    assert respuesta.status_code == 201


def test_encargado_de_comedor_no_puede_publicar_avisos(servicio_activo):
    cliente = cliente_de(crear_encargado("comedor@est.unap.edu.pe", "comedor"))

    respuesta = cliente.post(
        "/api/avisos/",
        {
            "titulo": "Feria",
            "mensaje": "Feria de ciencias.",
            "servicio": servicio_activo.id,
        },
        format="json",
    )

    assert respuesta.status_code == 403


def test_encargado_de_comedor_actualiza_el_menu():
    cliente = cliente_de(crear_encargado("comedor@est.unap.edu.pe", "comedor"))

    respuesta = cliente.post(
        "/api/comedor/menu/",
        {"dia": "Lunes", "comida": "almuerzo", "platos": ["Sopa", "Arroz"]},
        format="json",
    )

    assert respuesta.status_code == 201
    assert respuesta.data["platos"] == ["Sopa", "Arroz"]


def test_encargado_de_servicios_crea_un_servicio():
    cliente = cliente_de(crear_encargado("servicios@est.unap.edu.pe", "servicios"))

    respuesta = cliente.post(
        "/api/servicios/",
        {
            "nombre": "Biblioteca",
            "descripcion": "Horario de atención",
            "categoria": "avisos",
        },
        format="json",
    )

    assert respuesta.status_code == 201


def test_encargado_no_puede_gestionar_usuarios():
    cliente = cliente_de(crear_encargado("avisos@est.unap.edu.pe", "avisos"))

    assert cliente.get("/api/admin/usuarios/").status_code == 403


def test_superadmin_crea_un_encargado(superadmin):
    cliente = cliente_de(superadmin)

    respuesta = cliente.post(
        "/api/admin/usuarios/",
        {
            "nombre": "Encargado de Comedor",
            "correo": "comedor@est.unap.edu.pe",
            "contrasena": "Comedor2026",
            "rol": "comedor",
        },
        format="json",
    )

    assert respuesta.status_code == 201
    assert respuesta.data["rol"] == "comedor"
    assert respuesta.data["modulos"] == ["comedor"]
    assert Perfil.objects.get(usuario__username="comedor@est.unap.edu.pe").rol == "comedor"


def test_superadmin_cambia_el_area_de_un_encargado(superadmin):
    encargado = crear_encargado("avisos@est.unap.edu.pe", "avisos")
    cliente = cliente_de(superadmin)

    respuesta = cliente.patch(
        f"/api/admin/usuarios/{encargado.id}/",
        {"rol": "comedor"},
        format="json",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["rol"] == "comedor"
    encargado.refresh_from_db()
    assert encargado.perfil.rol == "comedor"
    assert encargado.is_staff is False


def test_estudiante_no_puede_crear_encargados(cliente_estudiante):
    respuesta = cliente_estudiante.post(
        "/api/admin/usuarios/",
        {
            "nombre": "Encargado",
            "correo": "otro@est.unap.edu.pe",
            "contrasena": "Clave2026",
            "rol": "avisos",
        },
        format="json",
    )

    assert respuesta.status_code == 403
