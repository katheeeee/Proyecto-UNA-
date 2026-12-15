from rest_framework.permissions import BasePermission

MODULOS_POR_ROL = {
    "estudiante": [],
    "superadmin": [
        "avisos",
        "comedor",
        "transporte",
        "medico",
        "social",
        "servicios",
        "usuarios",
    ],
    "avisos": ["avisos"],
    "comedor": ["comedor"],
    "transporte": ["transporte"],
    "medico": ["medico"],
    "social": ["social"],
    "servicios": ["servicios"],
}


def rol_efectivo(usuario):
    if usuario is None or not getattr(usuario, "is_authenticated", False):
        return "estudiante"
    perfil = getattr(usuario, "perfil", None)
    rol = getattr(perfil, "rol", "") if perfil is not None else ""
    if rol and rol != "estudiante":
        return rol
    if getattr(usuario, "is_superuser", False) or getattr(usuario, "is_staff", False):
        return "superadmin"
    return "estudiante"


def modulos_de(usuario):
    return list(MODULOS_POR_ROL.get(rol_efectivo(usuario), []))


def es_superadmin(usuario):
    return rol_efectivo(usuario) == "superadmin"


def es_gestor_modulo(usuario, modulo):
    rol = rol_efectivo(usuario)
    return rol == "superadmin" or rol == modulo


class EsGestorModulo(BasePermission):
    def __init__(self, modulo):
        self.modulo = modulo

    def has_permission(self, request, view):
        return es_gestor_modulo(request.user, self.modulo)


class EsSuperadmin(BasePermission):
    def has_permission(self, request, view):
        return es_superadmin(request.user)
