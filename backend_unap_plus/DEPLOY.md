# Despliegue UNA+ en AWS EC2

Backend Django + MySQL + Caddy en una instancia EC2 con HTTPS automático.

## Datos del servidor

| Dato | Valor |
|---|---|
| Instancia | `i-0f3ff9e0e1acbf71e` (`unaplus-backend`, `t3.micro`) |
| Región | `us-east-2` (Ohio) |
| Elastic IP | `18.224.85.228` |
| URL API | `https://18.224.85.228.sslip.io/api` |
| URL admin | `https://18.224.85.228.sslip.io/admin/` |
| Clave SSH | `~/Downloads/unaplus-key.pem` (usuario `ubuntu`) |
| Directorio | `/opt/unaplus` |
| Logs | `docker compose logs web` / `caddy` |

## Estructura

```
/opt/unaplus
├── app/                         código Django (se sube por tar/rsync)
├── data/mysql/                  datos de MySQL
├── data/media/                  imágenes de avisos y fotos
├── data/static/                 estáticos de Django (collectstatic)
├── backups/                     dumps diarios de MySQL
├── firebase-service-account.json
├── .env                         secretos (permisos 600)
├── Caddyfile
└── docker-compose.yml
```

Servicios: `db` (MySQL 8), `web` (Gunicorn, 2 workers), `caddy` (HTTPS y media).
MySQL y Gunicorn no se publican al exterior; solo Caddy escucha en 80/443.

## Operación

```bash
cd /opt/unaplus

sudo docker compose ps
sudo docker compose logs -f web
sudo docker compose restart web
sudo docker compose up -d --build       # tras actualizar el código
sudo docker compose exec web python manage.py migrate
sudo docker compose exec web python manage.py createsuperuser
```

Actualizar código desde la PC:

```bash
cd /home/ceviche/UNAPLUS-2026/backend_unap_plus
tar --exclude=.venv --exclude=__pycache__ --exclude='*.pyc' --exclude=db.sqlite3 \
    --exclude=.env.local --exclude=firebase-service-account.json --exclude=media \
    --exclude=staticfiles --exclude=.pytest_cache --exclude=.git -czf - . \
  | ssh -i ~/Downloads/unaplus-key.pem ubuntu@18.224.85.228 \
      'tar -xzf - -C /opt/unaplus/app'
ssh -i ~/Downloads/unaplus-key.pem ubuntu@18.224.85.228 \
  'cd /opt/unaplus && sudo docker compose up -d --build web'
```

## Tareas programadas (cron de root)

- Cada 5 minutos: `python manage.py enviar_recordatorios`.
- Diario 03:00: dump comprimido de MySQL en `/opt/unaplus/backups`, retención 7 días.

## APK

```bash
cd /home/ceviche/Proyecto-UNA-upload/integrante_1
flutter build apk --release \
  --dart-define=API_BASE_URL=https://18.224.85.228.sslip.io/api \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=719206871652-uqvincdphdch6t1vsea9eth6ffd2cv4j.apps.googleusercontent.com
```

Salida: `build/app/outputs/flutter-apk/app-release.apk`.
La firma release usa el keystore debug, por lo que Google Sign-In sigue funcionando con el SHA-1 ya registrado.

## Pendientes recomendados

- Restringir el puerto 22 del security group `unaplus-sg` a la IP propia.
- Rotar `GEMINI_API_KEY` porque se compartió en el chat.
- Cambiar contraseñas demo si el APK se distribuye ampliamente.
- Configurar alerta de presupuesto en AWS.
