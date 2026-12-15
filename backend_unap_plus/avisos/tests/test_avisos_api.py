import io

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image

from avisos.models import Aviso

pytestmark = pytest.mark.django_db


@pytest.fixture
def media_temporal(settings, tmp_path):
    settings.MEDIA_ROOT = tmp_path
    return tmp_path


def crear_imagen(nombre="afiche.jpg", formato="JPEG", tamano=(1200, 800)):
    buffer = io.BytesIO()
    Image.new("RGB", tamano, (30, 90, 150)).save(buffer, format=formato)
    return SimpleUploadedFile(
        nombre, buffer.getvalue(), content_type=f"image/{formato.lower()}"
    )


def aviso_valido(servicio=None, /, **cambios):
    datos = {
        "titulo": "Cambio de menú",
        "mensaje": "Hoy el menú será lentejas con arroz.",
        "servicio": servicio.id if servicio is not None else None,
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


# ---------------------- Imagen y fecha del evento ----------------------


def test_administrador_publica_un_aviso_con_imagen(
    cliente_admin, servicio_activo, media_temporal
):
    respuesta = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=crear_imagen()),
        format="multipart",
    )

    assert respuesta.status_code == 201
    url = respuesta.data["aviso"]["imagen_url"]
    assert url.startswith("http://testserver/media/avisos/")
    assert url.endswith(".jpg")
    aviso = Aviso.objects.get()
    assert aviso.imagen
    assert (media_temporal / aviso.imagen.name).exists()


def test_administrador_publica_un_aviso_con_fecha_de_evento(
    cliente_admin, servicio_activo
):
    respuesta = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, fecha_evento="2026-12-20T10:00:00-05:00"),
        format="json",
    )

    assert respuesta.status_code == 201
    assert respuesta.data["aviso"]["fecha_evento"] is not None
    assert Aviso.objects.get().fecha_evento is not None


def test_estudiante_no_puede_publicar_un_aviso_con_imagen(
    cliente_estudiante, servicio_activo, media_temporal
):
    respuesta = cliente_estudiante.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=crear_imagen()),
        format="multipart",
    )

    assert respuesta.status_code == 403
    assert Aviso.objects.count() == 0


def test_se_rechaza_un_archivo_que_no_es_imagen(
    cliente_admin, servicio_activo, media_temporal
):
    archivo = SimpleUploadedFile(
        "documento.jpg", b"esto no es una imagen", content_type="image/jpeg"
    )

    respuesta = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=archivo),
        format="multipart",
    )

    assert respuesta.status_code == 400
    assert "imagen" in respuesta.data["error"].lower()
    assert Aviso.objects.count() == 0


def test_se_rechaza_un_formato_no_permitido(
    cliente_admin, servicio_activo, media_temporal
):
    archivo = SimpleUploadedFile(
        "afiche.gif", b"GIF89a contenido falso", content_type="image/gif"
    )

    respuesta = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=archivo),
        format="multipart",
    )

    assert respuesta.status_code == 400
    assert Aviso.objects.count() == 0


def test_se_rechaza_una_imagen_de_mas_de_5_mb(
    cliente_admin, servicio_activo, media_temporal
):
    archivo = SimpleUploadedFile(
        "enorme.jpg", b"0" * (5 * 1024 * 1024 + 1), content_type="image/jpeg"
    )

    respuesta = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=archivo),
        format="multipart",
    )

    assert respuesta.status_code == 400
    assert "5 MB" in respuesta.data["error"]
    assert Aviso.objects.count() == 0


def test_administrador_reemplaza_la_imagen_y_se_borra_la_anterior(
    cliente_admin, servicio_activo, media_temporal
):
    crear = cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=crear_imagen("primera.jpg")),
        format="multipart",
    )
    aviso = Aviso.objects.get()
    ruta_anterior = media_temporal / aviso.imagen.name
    assert ruta_anterior.exists()

    respuesta = cliente_admin.patch(
        f"/api/avisos/{aviso.id}/",
        {"imagen": crear_imagen("segunda.jpg")},
        format="multipart",
    )

    assert respuesta.status_code == 200
    aviso.refresh_from_db()
    assert not ruta_anterior.exists()
    assert (media_temporal / aviso.imagen.name).exists()


def test_administrador_quita_la_imagen(
    cliente_admin, servicio_activo, media_temporal
):
    cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=crear_imagen()),
        format="multipart",
    )
    aviso = Aviso.objects.get()
    ruta = media_temporal / aviso.imagen.name

    respuesta = cliente_admin.patch(
        f"/api/avisos/{aviso.id}/",
        {"quitar_imagen": "true"},
        format="multipart",
    )

    assert respuesta.status_code == 200
    assert respuesta.data["imagen_url"] is None
    aviso.refresh_from_db()
    assert not aviso.imagen
    assert not ruta.exists()


def test_la_imagen_aparece_en_la_lista_publica(
    cliente, cliente_admin, servicio_activo, media_temporal
):
    cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=crear_imagen()),
        format="multipart",
    )

    respuesta = cliente.get("/api/avisos/")

    assert respuesta.status_code == 200
    assert respuesta.data[0]["imagen_url"].startswith(
        "http://testserver/media/avisos/"
    )


def test_al_borrar_el_aviso_se_borra_su_imagen(
    cliente_admin, servicio_activo, media_temporal
):
    cliente_admin.post(
        "/api/avisos/",
        aviso_valido(servicio_activo, imagen=crear_imagen()),
        format="multipart",
    )
    aviso = Aviso.objects.get()
    ruta = media_temporal / aviso.imagen.name

    respuesta = cliente_admin.delete(f"/api/avisos/{aviso.id}/")

    assert respuesta.status_code == 204
    assert not ruta.exists()


def test_administrador_quita_la_fecha_de_evento(
    cliente_admin, servicio_activo
):
    aviso = Aviso.objects.create(
        titulo="Con fecha",
        mensaje="m" * 12,
        servicio=servicio_activo,
        fecha_evento="2026-12-20T10:00:00-05:00",
    )

    respuesta = cliente_admin.patch(
        f"/api/avisos/{aviso.id}/", {"fecha_evento": ""}, format="json"
    )

    assert respuesta.status_code == 200
    assert respuesta.data["fecha_evento"] is None
    aviso.refresh_from_db()
    assert aviso.fecha_evento is None
