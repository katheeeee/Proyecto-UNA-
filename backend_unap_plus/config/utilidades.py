"""Funciones pequeñas compartidas por varias aplicaciones."""


def es_verdadero(valor):
    """Interpreta parámetros de URL como ?pendientes=1, true, si, sí."""
    if valor is None:
        return False
    return str(valor).strip().lower() in ("1", "true", "si", "sí", "yes")
