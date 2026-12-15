import pytest

from avisos.models import Aviso

pytestmark = pytest.mark.django_db


def aviso_valido(servicio, **cambios):
    datos = {
        "titulo": "Cambio de menú",
        "mensaje": "Hoy el menú será lentejas con arroz.",
        "servicio": servicio.id,
    }
    datos.update(cambios)
    return datos


# ---------------------- Publicar (RF06 / RF07) ----------------------


def test_administrador_publica_un_aviso_por_id_de_servicio(
    cliente_admin, administrador, servicio_activo
):
    respuesta = cliente_admin.post("/api/avisos/", aviso_valido(servicio_activo), format="json")

    assert respuesta.status_code == 201
    assert respuesta.data["aviso"]["servicio"] == "Comedor universitario"
    assert Aviso.objects.get().autor == administrador


def test_administrador_publica_un_aviso_por_nombre_de_servicio(cliente_admin, servicio_activo):
    respuesta = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, servicio="comedor UNIVERSITARIO"),
        format="json",
    )

    assert respuesta.status_code == 201


def test_estudiante_no_puede_publicar_avisos(cliente_estudiante, servicio_activo):
    respuesta = cliente_estudiante.post(
        "/api/avisos/", aviso_valido(servicio_activo), format="json"
    )

    assert respuesta.status_code == 403
    assert Aviso.objects.count() == 0


def test_sin_sesion_no_se_publican_avisos(cliente, servicio_activo):
    respuesta = cliente.post("/api/avisos/", aviso_valido(servicio_activo), format="json")

    assert respuesta.status_code == 401


def test_no_se_publica_un_aviso_de_un_servicio_inactivo(cliente_admin, servicio_inactivo):
    respuesta = cliente_admin.post(
        "/api/avisos/", aviso_valido(servicio_inactivo), format="json"
    )

    assert respuesta.status_code == 400
    assert "error" in respuesta.data
    assert Aviso.objects.count() == 0


def test_no_se_publica_un_aviso_de_un_servicio_inexistente(cliente_admin):
    respuesta = cliente_admin.post(
        "/api/avisos/",
        {"titulo": "Aviso", "mensaje": "Mensaje de prueba largo", "servicio": 9999},
        format="json",
    )

    assert respuesta.status_code == 400


@pytest.mark.parametrize(
    "cambios",
    [
        {"titulo": ""},
        {"titulo": "T" * 81},
        {"mensaje": "corto"},
        {"mensaje": ""},
    ],
)
def test_validaciones_del_aviso(cliente_admin, servicio_activo, cambios):
    respuesta = cliente_admin.post(
        "/api/avisos/", aviso_valido(servicio_activo, **cambios), format="json"
    )

    assert respuesta.status_code == 400
    assert Aviso.objects.count() == 0


def test_faltan_datos(cliente_admin, servicio_activo):
    respuesta = cliente_admin.post("/api/avisos/", {"titulo": "Solo título"}, format="json")

    assert respuesta.status_code == 400


# ---------------------- Consultar (RF06) ----------------------


def test_la_lista_es_publica_y_solo_muestra_avisos_de_servicios_activos(
    cliente, cliente_admin, servicio_activo, servicio_inactivo
):
    cliente_admin.post("/api/avisos/", aviso_valido(servicio_activo), format="json")
    Aviso.objects.create(titulo="Oculto", mensaje="x" * 20, servicio=servicio_inactivo)

    publico = cliente.get("/api/avisos/")
    admin = cliente_admin.get("/api/avisos/")

    assert [a["titulo"] for a in publico.data] == ["Cambio de menú"]
    assert len(admin.data) == 2


def test_filtrar_avisos_por_servicio(cliente, servicio_activo):
    from servicios.models import Servicio

    medico = Servicio.objects.create(nombre="Servicio médico", descripcion="d", categoria="medico")
    Aviso.objects.create(titulo="Comedor", mensaje="m" * 12, servicio=servicio_activo)
    Aviso.objects.create(titulo="Médico", mensaje="m" * 12, servicio=medico)

    por_nombre = cliente.get("/api/avisos/", {"servicio": "Servicio médico"})
    por_id = cliente.get(f"/api/avisos/?servicio={servicio_activo.id}")

    assert [a["titulo"] for a in por_nombre.data] == ["Médico"]
    assert [a["titulo"] for a in por_id.data] == ["Comedor"]


def test_el_detalle_de_un_aviso_de_servicio_inactivo_es_404_para_el_publico(
    cliente, cliente_admin, servicio_inactivo
):
    aviso = Aviso.objects.create(titulo="Oculto", mensaje="m" * 12, servicio=servicio_inactivo)

    assert cliente.get(f"/api/avisos/{aviso.id}/").status_code == 404
    assert cliente_admin.get(f"/api/avisos/{aviso.id}/").status_code == 200


# ---------------------- Editar y borrar (RF07) ----------------------


def test_administrador_edita_un_aviso(cliente_admin, servicio_activo):
    aviso = Aviso.objects.create(titulo="Viejo", mensaje="m" * 12, servicio=servicio_activo)

    respuesta = cliente_admin.patch(
        f"/api/avisos/{aviso.id}/", {"titulo": "Nuevo título"}, format="json"
    )

    assert respuesta.status_code == 200
    assert respuesta.data["titulo"] == "Nuevo título"


def test_editar_un_aviso_valida_las_reglas(cliente_admin, servicio_activo):
    aviso = Aviso.objects.create(titulo="Viejo", mensaje="m" * 12, servicio=servicio_activo)

    respuesta = cliente_admin.patch(
        f"/api/avisos/{aviso.id}/", {"mensaje": "corto"}, format="json"
    )

    assert respuesta.status_code == 400
    aviso.refresh_from_db()
    assert aviso.mensaje == "m" * 12


def test_mover_un_aviso_a_un_servicio_inactivo_se_rechaza(
    cliente_admin, servicio_activo, servicio_inactivo
):
    aviso = Aviso.objects.create(titulo="Viejo", mensaje="m" * 12, servicio=servicio_activo)

    respuesta = cliente_admin.patch(
        f"/api/avisos/{aviso.id}/", {"servicio": servicio_inactivo.id}, format="json"
    )

    assert respuesta.status_code == 400


def test_estudiante_no_edita_ni_borra_avisos(cliente_estudiante, servicio_activo):
    aviso = Aviso.objects.create(titulo="Viejo", mensaje="m" * 12, servicio=servicio_activo)

    editar = cliente_estudiante.patch(
        f"/api/avisos/{aviso.id}/", {"titulo": "X"}, format="json"
    )
    borrar = cliente_estudiante.delete(f"/api/avisos/{aviso.id}/")

    assert editar.status_code == 403
    assert borrar.status_code == 403
    assert Aviso.objects.count() == 1


def test_administrador_borra_un_aviso(cliente_admin, servicio_activo):
    aviso = Aviso.objects.create(titulo="Viejo", mensaje="m" * 12, servicio=servicio_activo)

    respuesta = cliente_admin.delete(f"/api/avisos/{aviso.id}/")

    assert respuesta.status_code == 204
    assert Aviso.objects.count() == 0
