#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [ ! -f .env.local ]; then
  echo "Falta .env.local con las variables de entorno" >&2
  exit 1
fi
set -a
source .env.local
set +a
exec .venv/bin/python manage.py runserver 0.0.0.0:8000
