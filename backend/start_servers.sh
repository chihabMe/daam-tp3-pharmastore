#!/usr/bin/env bash
set -euo pipefail

BACKEND_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BACKEND_DIR"

echo "1. Ensuring PostgreSQL 16 container is running..."
if ! docker ps --format '{{.Names}}' | grep -q '^pharmacy_tp3_db$'; then
  if docker ps -a --format '{{.Names}}' | grep -q '^pharmacy_tp3_db$'; then
    docker start pharmacy_tp3_db >/dev/null
  else
    docker run -d \
      --name pharmacy_tp3_db \
      --restart unless-stopped \
      -e POSTGRES_DB=pharmacy_db \
      -e POSTGRES_USER=postgres \
      -e POSTGRES_PASSWORD=postgres \
      -p 5432:5432 \
      -v pharmacy_tp3_pgdata:/var/lib/postgresql/data \
      postgres:16-alpine >/dev/null
  fi
fi

for i in $(seq 1 30); do
  if docker exec pharmacy_tp3_db pg_isready -U postgres -d pharmacy_db >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

echo "2. Running Django migrations & seeding data..."
.venv/bin/python manage.py makemigrations api --noinput
.venv/bin/python manage.py migrate --noinput
.venv/bin/python manage.py seed_db

echo "3. Stopping previous Gunicorn processes (if any)..."
pkill -f "gunicorn config.wsgi:application" 2>/dev/null || true
sleep 1

echo "4. Starting HTTP portal & API server on 0.0.0.0:8000..."
nohup .venv/bin/gunicorn config.wsgi:application \
  --bind 0.0.0.0:8000 \
  --workers 3 \
  --no-control-socket \
  --access-logfile "$BACKEND_DIR/http_access.log" \
  --error-logfile "$BACKEND_DIR/http_error.log" \
  > /dev/null 2>&1 &

echo "5. Starting HTTPS (SSL) API server on 0.0.0.0:8443..."
nohup .venv/bin/gunicorn config.wsgi:application \
  --bind 0.0.0.0:8443 \
  --certfile "$BACKEND_DIR/certs/pharmastore.crt" \
  --keyfile "$BACKEND_DIR/certs/pharmastore.key" \
  --workers 3 \
  --access-logfile "$BACKEND_DIR/https_access.log" \
  --error-logfile "$BACKEND_DIR/https_error.log" \
  > /dev/null 2>&1 &

sleep 2
echo "Servers started!"
echo "  Download Portal & Web App: http://127.0.0.1:8000/"
echo "  HTTPS SSL API:             https://127.0.0.1:8443/api/health/"
