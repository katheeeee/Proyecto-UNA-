# Backend UNA+ (Django REST Framework + MySQL)

Backend único de UNA+ que reúne los componentes del equipo:

| App | Componente | RF |
|---|---|---|
| `cuentas` | Registro, inicio de sesión, perfil, administración de usuarios | RF01, RF07 |
| `horario` | Horario semanal del estudiante | RF02 |
| `actividades` | Tareas, evaluaciones y actividades | RF03 |
| `recordatorios` | Recordatorios y notificaciones push (Firebase) | RF04 |
| `servicios` | Servicios universitarios (comedor, transporte, médico) | RF05, RF07 |
| `avisos` | Avisos y comunicados institucionales | RF06, RF07 |
| `inicio` | Resumen para la pantalla de inicio | — |

Reemplaza a `backend_servicios` y `backend_gestion_actividades` (no los borres hasta confirmar que todo funciona).

## 1. Puesta en marcha (Windows, XAMPP)

1. Abre XAMPP y enciende **MySQL**.
2. En phpMyAdmin crea la base de datos:
   ```sql
   CREATE DATABASE unap_plus CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```
3. En PowerShell, dentro de `backend_unap_plus`, activa tu entorno virtual e instala:
   ```
   pip install -r requirements.txt
   ```
4. Crea las tablas:
   ```
   python manage.py makemigrations
   python manage.py migrate
   ```
   (`makemigrations` genera la carpeta `migrations/` de cada app: **sube esos archivos a Git**.)
5. Crea tu administrador y los servicios iniciales:
   ```
   python manage.py createsuperuser
   python manage.py cargar_servicios_piloto
   ```
6. Enciende el servidor:
   ```
   python manage.py runserver 0.0.0.0:8000
   ```
   Panel web de administración: http://127.0.0.1:8000/admin/

## 2. Pruebas automáticas (Pytest)

```
python -m pytest
```
Usa la base `test_unap_plus` (se crea y se borra sola). Si MySQL no está encendido, puedes probar con SQLite:
`$env:UNAP_DB="sqlite"; python -m pytest`

## 3. Autenticación

Se obtiene el token con `POST /api/auth/login/` o `POST /api/auth/registro/` y se envía en cada petición:

```
Authorization: Bearer <token>        (app Flutter)
Authorization: Token <token>         (Postman, también funciona)
```

Sin token, solo son públicos: login, registro, `GET /api/servicios/…` y `GET /api/avisos/…`.

## 4. Endpoints

| Método y ruta | Quién | Descripción |
|---|---|---|
| `POST /api/auth/registro/` | público | `{correo, contrasena, nombre, escuela_profesional?, codigo?}` → `{token, usuario}` |
| `POST /api/auth/login/` | público | `{correo, contrasena}` → `{token, usuario}` (401 si es incorrecto) |
| `POST /api/auth/logout/` | sesión | Invalida el token |
| `GET/PATCH /api/auth/perfil/` | sesión | Ver o editar `{nombre, escuela_profesional, codigo}` |
| `POST /api/auth/cambiar-contrasena/` | sesión | `{actual, nueva}` → nuevo token |
| `GET /api/inicio/` | sesión | Resumen: clases de hoy, actividades pendientes, recordatorios sin leer, avisos |
| `GET/POST /api/horario/` | sesión | Mi horario (`?dia=Lunes`, `?hoy=1`) / agregar clase |
| `GET/PATCH/DELETE /api/horario/<id>/` | sesión (dueño) | Una clase |
| `GET/POST /api/actividades/` | sesión | Mis actividades (`?tipo=`, `?curso=`, `?pendientes=1`, `?proximos=7`) / registrar |
| `GET/PATCH/DELETE /api/actividades/<id>/` | sesión (dueño) | Ver, editar, marcar `completada`, borrar |
| `GET /api/recordatorios/` | sesión | Mis recordatorios (`?pendientes=1` = los que ya tocan y no leí) |
| `POST /api/recordatorios/<id>/leido/` | sesión | Marcar uno como leído |
| `POST /api/recordatorios/leer-todos/` | sesión | Marcar todos los vigentes como leídos |
| `POST/DELETE /api/dispositivos/` | sesión | Registrar / quitar el token de Firebase `{token, plataforma?}` |
| `GET /api/servicios/` | público | Servicios activos (`?categoria=`; admin: `?todos=1`) |
| `GET /api/servicios/<id>/` | público | Detalle (los inactivos solo los ve el administrador) |
| `POST /api/servicios/` | admin | Crear servicio |
| `PUT/PATCH /api/servicios/<id>/` | admin | Editar o activar/desactivar |
| `GET /api/avisos/` | público | Avisos de servicios activos (`?servicio=id o nombre`) |
| `GET /api/avisos/<id>/` | público | Un aviso |
| `POST /api/avisos/` | admin | Publicar `{titulo, mensaje, servicio}` (el servicio debe estar activo) |
| `PATCH/DELETE /api/avisos/<id>/` | admin | Editar o borrar |
| `GET /api/admin/usuarios/` | admin | Usuarios (`?rol=`, `?activo=`, `?q=`) |
| `GET/PATCH /api/admin/usuarios/<id>/` | admin | Ver; `{activo, rol}` para activar/desactivar o cambiar rol |
| `POST /api/token/` | público | `{username, password}` → `{token}` (el de Postman de antes) |

## 5. Dirección del servidor desde la app Flutter

| Dónde corre la app | URL base |
|---|---|
| Emulador de Android | `http://10.0.2.2:8000/api/` |
| Celular real (mismo Wi-Fi) | `http://<IP de tu PC>:8000/api/` |
| Windows / navegador | `http://127.0.0.1:8000/api/` |

## 6. Recordatorios y notificaciones push

Al registrar una actividad se programan recordatorios (solo los que aún no pasaron):

| Tipo | Avisos |
|---|---|
| `evaluacion` | 3 días antes, 1 día antes y 2 horas antes |
| `tarea` | 1 día antes y 2 horas antes |
| `actividad` | 1 hora antes |

Si se cambia la fecha o el tipo, se recalculan; si se marca `completada`, se cancelan.
La app puede mostrarlos con `GET /api/recordatorios/?pendientes=1`.

Para el envío push con Firebase:
1. `pip install firebase-admin`
2. Descarga el JSON de la cuenta de servicio de Firebase (nunca lo subas a Git) y apunta a él:
   `$env:FIREBASE_CREDENTIALS="C:\ruta\firebase-credenciales.json"`
3. La app registra el token del celular con `POST /api/dispositivos/`.
4. Ejecuta cada minuto (Programador de tareas de Windows): `python manage.py enviar_recordatorios`
   (con `--simular` se prueba sin Firebase).

## 7. Decisiones tomadas

- Contraseña: mínimo 8 caracteres. El registro solo acepta correos institucionales `@est.unap.edu.pe` (el administrador puede iniciar sesión con su usuario `admin`).
- Los administradores no se registran por la API: se crean con `createsuperuser` o desde el panel (`rol`).
- Tipos de actividad del backend: `tarea`, `evaluacion`, `actividad`. En la app, «examen» equivale a `evaluacion`; «proyecto» y «trabajo grupal», a `actividad`.
- La fecha de entrega debe ser futura al registrar o al cambiarla.
- Un servicio inactivo no se muestra al público (ni él ni sus avisos); el administrador sí lo ve y puede reactivarlo.

## 8. Contrato de integración

Ver `../CONTRATO_API.md` para el contrato resumido (endpoints, auth, campos y reglas) que debe usar Flutter/web.
