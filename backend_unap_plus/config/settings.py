"""
Configuración de Django para el backend unificado de UNA+.

Variables de entorno opcionales (todas tienen un valor por defecto de desarrollo):
  UNAP_DB            "mysql" (por defecto) o "sqlite"
  UNAP_DB_NAME / UNAP_DB_USER / UNAP_DB_PASSWORD / UNAP_DB_HOST / UNAP_DB_PORT
  UNAP_SECRET_KEY    clave secreta (obligatoria si UNAP_DEBUG=0)
  UNAP_DEBUG         "1" (por defecto) o "0"
  UNAP_ALLOWED_HOSTS lista separada por comas (solo si UNAP_DEBUG=0)
  FIREBASE_CREDENTIALS  ruta al JSON de la cuenta de servicio de Firebase
  HORARIO_IA_PROVEEDOR  "anthropic" (por defecto) o "gemini"
  ANTHROPIC_API_KEY / ANTHROPIC_MODELO  credencial y modelo para Anthropic
  GEMINI_API_KEY / GEMINI_MODELO  credencial y modelo para Gemini
"""
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

DEBUG = os.environ.get("UNAP_DEBUG", "1") == "1"

SECRET_KEY = os.environ.get(
    "UNAP_SECRET_KEY",
    "django-insecure-unap-plus-solo-para-desarrollo",
)
if not DEBUG and SECRET_KEY.startswith("django-insecure"):
    raise RuntimeError("Define UNAP_SECRET_KEY cuando UNAP_DEBUG=0.")

# En desarrollo se aceptan todos los hosts para que el emulador de Android
# (10.0.2.2) y el celular por Wi-Fi puedan llegar al servidor.
if DEBUG:
    ALLOWED_HOSTS = ["*"]
else:
    ALLOWED_HOSTS = [
        h.strip()
        for h in os.environ.get("UNAP_ALLOWED_HOSTS", "").split(",")
        if h.strip()
    ]

INSTALLED_APPS = [
    "corsheaders",
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "rest_framework",
    "rest_framework.authtoken",
    # Componentes de UNA+
    "cuentas",
    "horario",
    "actividades",
    "recordatorios",
    "servicios",
    "avisos",
    "comedor",
    "medico",
    "social",
    "transporte",
    "inicio",
]

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "corsheaders.middleware.CorsMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "config.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "config.wsgi.application"

if os.environ.get("UNAP_DB", "mysql") == "sqlite":
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.sqlite3",
            "NAME": BASE_DIR / "db.sqlite3",
        }
    }
else:
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.mysql",
            "NAME": os.environ.get("UNAP_DB_NAME", "unap_plus"),
            "USER": os.environ.get("UNAP_DB_USER", "root"),
            "PASSWORD": os.environ.get("UNAP_DB_PASSWORD", ""),
            "HOST": os.environ.get("UNAP_DB_HOST", "localhost"),
            "PORT": os.environ.get("UNAP_DB_PORT", "3306"),
            "OPTIONS": {"charset": "utf8mb4"},
        }
    }

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

LANGUAGE_CODE = "es"
TIME_ZONE = "America/Lima"
USE_I18N = True
USE_TZ = True

STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"

MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

CSRF_TRUSTED_ORIGINS = [
    origen.strip()
    for origen in os.environ.get("UNAP_CSRF_TRUSTED_ORIGINS", "").split(",")
    if origen.strip()
]

if not DEBUG:
    SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")

REST_FRAMEWORK = {
    # "Bearer <token>" (lo usa la app Flutter) y "Token <token>" (Postman).
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "cuentas.autenticacion.BearerTokenAuthentication",
        "rest_framework.authentication.TokenAuthentication",
    ],
    # Por seguridad todo exige sesión; las vistas públicas lo declaran aparte.
    "DEFAULT_PERMISSION_CLASSES": [
        "rest_framework.permissions.IsAuthenticated",
    ],
}

CORS_ALLOW_ALL_ORIGINS = True

# Notificaciones push (Firebase Cloud Messaging)
FIREBASE_CREDENTIALS = os.environ.get("FIREBASE_CREDENTIALS", "")
