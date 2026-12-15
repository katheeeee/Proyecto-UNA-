import pytest

from comedor.models import MenuComedor, ObjetoExtraviado

pytestmark = pytest.mark.django_db


def menu(**c):
    d = {"dia": "Lunes", "comida": "almuerzo", "platos": ["Sopa", "Arroz"]}
    d.update(c)
    return d


def test_menu_es_publico_y_trae_horarios(cliente):
    MenuComedor.objects.create(dia=1, comida="almuerzo", platos="Sopa\nArroz")
    r = cliente.get("/api/comedor/menu/")
    assert r.status_code == 200
    assert r.data["horarios"]["desayuno"] == {"inicio": "06:30", "fin": "09:00"}
    assert r.data["menus"][0]["dia"] == "Lunes"
    assert r.data["menus"][0]["platos"] == ["Sopa", "Arroz"]


def test_admin_crea_y_reemplaza_menu(cliente_admin):
    assert cliente_admin.post("/api/comedor/menu/", menu(), format="json").status_code == 201
    r = cliente_admin.post("/api/comedor/menu/", menu(platos=["Otro"]), format="json")
    assert r.status_code == 200
    assert MenuComedor.objects.get().platos == "Otro"


def test_estudiante_no_cambia_el_menu(cliente_estudiante):
    assert cliente_estudiante.post("/api/comedor/menu/", menu(), format="json").status_code == 403


def test_menu_rechaza_sabado_y_lista_vacia(cliente_admin):
    assert cliente_admin.post("/api/comedor/menu/", menu(dia="Sábado"), format="json").status_code == 400
    assert cliente_admin.post("/api/comedor/menu/", menu(platos=[" "]), format="json").status_code == 400


def test_extraviados_exigen_sesion(cliente):
    assert cliente.get("/api/comedor/extraviados/").status_code == 401


def test_reportar_listar_y_resolver(cliente_estudiante, cliente_otro):
    r = cliente_estudiante.post(
        "/api/comedor/extraviados/",
        {"tipo": "perdido", "titulo": "Casaca azul", "lugar": "Comedor"},
        format="json",
    )
    assert r.status_code == 201 and r.data["es_mio"] is True
    pk = r.data["id"]
    visto_por_otro = cliente_otro.get("/api/comedor/extraviados/").data
    assert len(visto_por_otro) == 1 and visto_por_otro[0]["es_mio"] is False
    assert cliente_otro.patch(f"/api/comedor/extraviados/{pk}/", {"resuelto": True}, format="json").status_code == 403
    assert cliente_otro.delete(f"/api/comedor/extraviados/{pk}/").status_code == 403
    assert cliente_estudiante.patch(f"/api/comedor/extraviados/{pk}/", {"resuelto": True}, format="json").status_code == 200
    assert cliente_otro.get("/api/comedor/extraviados/").data == []
    assert len(cliente_otro.get("/api/comedor/extraviados/?resueltos=1").data) == 1


def test_admin_puede_borrar_y_titulo_es_obligatorio(cliente_admin, cliente_estudiante):
    assert cliente_estudiante.post(
        "/api/comedor/extraviados/", {"tipo": "perdido", "titulo": "  "}, format="json"
    ).status_code == 400
    o = cliente_estudiante.post(
        "/api/comedor/extraviados/", {"tipo": "encontrado", "titulo": "Llaves"}, format="json"
    ).data
    assert cliente_admin.delete(f"/api/comedor/extraviados/{o['id']}/").status_code == 204
    assert ObjetoExtraviado.objects.count() == 0
