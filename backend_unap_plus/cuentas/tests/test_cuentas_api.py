import pytest
from django.contrib.auth import get_user_model
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from cuentas.models import Perfil

User = get_user_model()
pytestmark = pytest.mark.django_db

REGISTRO = {
    "correo": "Maria@est.unap.edu.pe",
    "contrasena": "clave12345",
    "nombre": "María Condori",
    "escuela_profesional": "Ingeniería de Sistemas",
    "codigo": "201234",
}


def test_registro_correcto_devuelve_token_y_crea_perfil(cliente):
    respuesta = cliente.post("/api/auth/registro/", REGISTRO, format="json")

    assert respuesta.status_code == 201
    assert respuesta.data["token"]
    assert respuesta.data["usuario"]["correo"] == "maria@est.unap.edu.pe"
    assert respuesta.data["usuario"]["rol"] == "estudiante"
    assert Perfil.objects.get(
        usuario__username="maria@est.unap.edu.pe"
    ).codigo_estudiante == "201234"


def test_registro_rechaza_correo_repetido_sin_importar_mayusculas(cliente):
    cliente.post("/api/auth/registro/", REGISTRO, format="json")
    repetido = dict(REGISTRO, correo="MARIA@EST.UNAP.EDU.PE")

    respuesta = cliente.post("/api/auth/registro/", repetido, format="json")

    assert respuesta.status_code == 400
    assert "correo" in respuesta.data
    assert User.objects.count() == 1


def test_registro_rechaza_contrasena_corta(cliente):
    respuesta = cliente.post(
        "/api/auth/registro/", dict(REGISTRO, contrasena="1234567"), format="json"
    )

    assert respuesta.status_code == 400
    assert "contrasena" in respuesta.data


def test_registro_rechaza_correo_invalido(cliente):
    respuesta = cliente.post(
        "/api/auth/registro/", dict(REGISTRO, correo="no-es-correo"), format="json"
    )

    assert respuesta.status_code == 400


def test_registro_rechaza_correo_no_institucional(cliente):
    respuesta = cliente.post(
        "/api/auth/registro/",
        dict(REGISTRO, correo="estudiante@gmail.com"),
        format="json",
    )

    assert respuesta.status_code == 400
    assert "correo" in respuesta.data
    assert "Use su correo institucional (@est.unap.edu.pe)." in respuesta.data["correo"]


def test_registro_no_crea_administradores(cliente):
    datos = dict(REGISTRO, is_staff=True, rol="administrador")

    respuesta = cliente.post("/api/auth/registro/", datos, format="json")

    assert respuesta.status_code == 201
    assert respuesta.data["usuario"]["rol"] == "estudiante"


def test_login_correcto(cliente, estudiante):
    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "ana@est.unap.edu.pe", "contrasena": "clave12345"},
        format="json",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["token"]
    assert respuesta.data["usuario"]["nombre"] == "Ana Quispe"


def test_login_acepta_correo_con_mayusculas(cliente, estudiante):
    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "ANA@EST.UNAP.EDU.PE", "contrasena": "clave12345"},
        format="json",
    )

    assert respuesta.status_code == 200


def test_login_incorrecto_devuelve_401(cliente, estudiante):
    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "ana@est.unap.edu.pe", "contrasena": "otra-clave"},
        format="json",
    )

    assert respuesta.status_code == 401


def test_login_de_usuario_desactivado_devuelve_401(cliente, estudiante):
    estudiante.is_active = False
    estudiante.save()

    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "ana@est.unap.edu.pe", "contrasena": "clave12345"},
        format="json",
    )

    assert respuesta.status_code == 401


def test_administrador_entra_con_su_usuario(cliente, administrador):
    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "admin", "contrasena": "clave12345"},
        format="json",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["usuario"]["rol"] == "superadmin"
    assert "usuarios" in respuesta.data["usuario"]["modulos"]


def test_perfil_sin_token_devuelve_401(cliente):
    assert cliente.get("/api/auth/perfil/").status_code == 401


def test_perfil_con_bearer(cliente_estudiante):
    respuesta = cliente_estudiante.get("/api/auth/perfil/")

    assert respuesta.status_code == 200
    assert respuesta.data["correo"] == "ana@est.unap.edu.pe"
    assert respuesta.data["escuela_profesional"] == "Ingeniería de Sistemas"


def test_perfil_tambien_acepta_cabecera_token_de_postman(estudiante):
    token = Token.objects.create(user=estudiante)
    cliente = APIClient()
    cliente.credentials(HTTP_AUTHORIZATION=f"Token {token.key}")

    assert cliente.get("/api/auth/perfil/").status_code == 200


def test_actualizar_perfil(cliente_estudiante):
    respuesta = cliente_estudiante.patch(
        "/api/auth/perfil/",
        {"nombre": "Ana María Quispe", "codigo": "209999"},
        format="json",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["nombre"] == "Ana María Quispe"
    assert respuesta.data["codigo"] == "209999"
    assert respuesta.data["escuela_profesional"] == "Ingeniería de Sistemas"


def test_logout_invalida_el_token(cliente_estudiante):
    assert cliente_estudiante.post("/api/auth/logout/").status_code == 200

    assert cliente_estudiante.get("/api/auth/perfil/").status_code == 401


def test_cambiar_contrasena_con_clave_actual_incorrecta(cliente_estudiante):
    respuesta = cliente_estudiante.post(
        "/api/auth/cambiar-contrasena/",
        {"actual": "mala", "nueva": "nueva-clave-1"},
        format="json",
    )

    assert respuesta.status_code == 400


def test_cambiar_contrasena_correctamente(cliente, cliente_estudiante):
    respuesta = cliente_estudiante.post(
        "/api/auth/cambiar-contrasena/",
        {"actual": "clave12345", "nueva": "nueva-clave-1"},
        format="json",
    )
    assert respuesta.status_code == 200
    assert respuesta.data["token"]

    viejo = cliente.post(
        "/api/auth/login/",
        {"correo": "ana@est.unap.edu.pe", "contrasena": "clave12345"},
        format="json",
    )
    nuevo = cliente.post(
        "/api/auth/login/",
        {"correo": "ana@est.unap.edu.pe", "contrasena": "nueva-clave-1"},
        format="json",
    )
    assert viejo.status_code == 401
    assert nuevo.status_code == 200


# ----------------------- Administración de usuarios -----------------------


def test_estudiante_no_puede_listar_usuarios(cliente_estudiante):
    assert cliente_estudiante.get("/api/admin/usuarios/").status_code == 403


def test_administrador_lista_usuarios_y_filtra_por_rol(
    cliente_admin, estudiante, otro_estudiante, administrador
):
    todos = cliente_admin.get("/api/admin/usuarios/")
    estudiantes = cliente_admin.get("/api/admin/usuarios/?rol=estudiante")
    admins = cliente_admin.get("/api/admin/usuarios/?rol=administrador")

    assert todos.status_code == 200
    assert len(todos.data) == 3
    assert len(estudiantes.data) == 2
    assert [u["rol"] for u in admins.data] == ["superadmin"]


def test_administrador_busca_usuarios_por_nombre(cliente_admin, estudiante, otro_estudiante):
    respuesta = cliente_admin.get("/api/admin/usuarios/?q=quispe")

    assert [u["correo"] for u in respuesta.data] == ["ana@est.unap.edu.pe"]


def test_administrador_desactiva_estudiante_y_este_ya_no_entra(
    cliente, cliente_admin, estudiante
):
    respuesta = cliente_admin.patch(
        f"/api/admin/usuarios/{estudiante.id}/", {"activo": False}, format="json"
    )

    assert respuesta.status_code == 200
    assert respuesta.data["activo"] is False
    login = cliente.post(
        "/api/auth/login/",
        {"correo": "ana@est.unap.edu.pe", "contrasena": "clave12345"},
        format="json",
    )
    assert login.status_code == 401


def test_administrador_cambia_rol_de_un_usuario(cliente_admin, estudiante):
    respuesta = cliente_admin.patch(
        f"/api/admin/usuarios/{estudiante.id}/", {"rol": "administrador"}, format="json"
    )

    assert respuesta.status_code == 200
    estudiante.refresh_from_db()
    assert estudiante.is_staff is True


def test_administrador_no_puede_desactivarse_a_si_mismo(cliente_admin, administrador):
    respuesta = cliente_admin.patch(
        f"/api/admin/usuarios/{administrador.id}/", {"activo": False}, format="json"
    )

    assert respuesta.status_code == 400
    administrador.refresh_from_db()
    assert administrador.is_active is True


def test_estudiante_no_puede_modificar_usuarios(cliente_estudiante, otro_estudiante):
    respuesta = cliente_estudiante.patch(
        f"/api/admin/usuarios/{otro_estudiante.id}/", {"activo": False}, format="json"
    )

    assert respuesta.status_code == 403


def test_login_de_administrador_con_su_correo(cliente, administrador):
    respuesta = cliente.post(
        "/api/auth/login/",
        {"correo": "admin@est.unap.edu.pe", "contrasena": "clave12345"},
        format="json",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["usuario"]["rol"] == "superadmin"
