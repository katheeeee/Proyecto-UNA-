import io
import uuid

from django.core.files.base import ContentFile
from PIL import Image, ImageOps, UnidentifiedImageError

TAMANO_MAXIMO = 5 * 1024 * 1024
LADO_MAXIMO = 1600
CALIDAD_JPEG = 85

TIPOS_PERMITIDOS = {
    "image/jpeg": "image/jpeg",
    "image/png": "image/png",
    "image/webp": "image/webp",
}
EXTENSIONES_PERMITIDAS = {
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".png": "image/png",
    ".webp": "image/webp",
}


class ImagenInvalida(ValueError):
    pass


def _tipo(archivo):
    content_type = (getattr(archivo, "content_type", "") or "").lower().strip()
    if content_type in TIPOS_PERMITIDOS:
        return TIPOS_PERMITIDOS[content_type]
    nombre = (getattr(archivo, "name", "") or "").lower()
    for extension, tipo in EXTENSIONES_PERMITIDAS.items():
        if nombre.endswith(extension):
            return tipo
    return None


def preparar_imagen(archivo):
    if _tipo(archivo) is None:
        raise ImagenInvalida("Formato no válido. Usa una imagen JPG, PNG o WEBP.")
    if getattr(archivo, "size", 0) > TAMANO_MAXIMO:
        raise ImagenInvalida("La imagen supera el tamaño máximo de 5 MB.")

    try:
        with Image.open(io.BytesIO(archivo.read())) as imagen:
            imagen = ImageOps.exif_transpose(imagen)
            imagen.thumbnail((LADO_MAXIMO, LADO_MAXIMO), Image.LANCZOS)
            if imagen.mode in ("RGBA", "LA") or (
                imagen.mode == "P" and "transparency" in imagen.info
            ):
                fondo = Image.new("RGBA", imagen.size, (255, 255, 255, 255))
                fondo.alpha_composite(imagen.convert("RGBA"))
                imagen = fondo
            imagen = imagen.convert("RGB")
            salida = io.BytesIO()
            imagen.save(salida, format="JPEG", quality=CALIDAD_JPEG, optimize=True)
    except (UnidentifiedImageError, OSError, ValueError) as error:
        raise ImagenInvalida("El archivo no es una imagen válida.") from error

    return ContentFile(salida.getvalue(), name=f"{uuid.uuid4().hex}.jpg")
