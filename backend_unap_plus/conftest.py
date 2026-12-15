import pytest
from django.contrib.auth import get_user_model
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from cuentas.models import Perfil
from servicios.models import Servicio

User = get_user_model()


def cliente_con_token(usuario):
    token, _ = Token.objects.get_or_create(user=usuario)
    cliente = APIClient()
    cliente.credentials(HTTP_AUTHORIZATION=f"Bearer {token.key}")
    return cliente


def crear_estudiante(correo, nombre):
    usuario = User.objects.create_user(
        username=correo, email=correo, password="clave12345", first_name=nombre
    )
    Perfil.objects.create(
        usuario=usuario,
        nombre_completo=nombre,
        escuela_profesional="Ingeniería de Sistemas",
    )
    return usuario


@pytest.fixture
def cliente():
    return APIClient()


@pytest.fixture
def estudiante(db):
    return crear_estudiante("ana@est.unap.edu.pe", "Ana Quispe")


@pytest.fixture
def otro_estudiante(db):
    return crear_estudiante("luis@est.unap.edu.pe", "Luis Mamani")


@pytest.fixture
def administrador(db):
    return User.objects.create_user(
        username="admin",
        email="admin@est.unap.edu.pe",
        password="clave12345",
        is_staff=True,
    )


@pytest.fixture
def cliente_estudiante(estudiante):
    return cliente_con_token(estudiante)


@pytest.fixture
def cliente_otro(otro_estudiante):
    return cliente_con_token(otro_estudiante)


@pytest.fixture
def cliente_admin(administrador):
    return cliente_con_token(administrador)


@pytest.fixture
def servicio_activo(db):
    return Servicio.objects.create(
        nombre="Comedor universitario",
        descripcion="Menú del día",
        categoria="comedor",
        estado=True,
    )


@pytest.fixture
def servicio_inactivo(db):
    return Servicio.objects.create(
        nombre="Transporte universitario",
        descripcion="Rutas suspendidas",
        categoria="transporte",
        estado=False,
    )
