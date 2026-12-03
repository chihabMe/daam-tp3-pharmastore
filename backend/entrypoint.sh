#!/bin/bash
set -e

echo "Waiting for PostgreSQL database at ${DB_HOST}:${DB_PORT}..."
python << 'EOF'
import os
import sys
import time
import psycopg2

db_name = os.environ.get('DB_NAME', 'pharmacy_db')
user = os.environ.get('DB_USER', 'postgres')
password = os.environ.get('DB_PASSWORD', 'postgres')
host = os.environ.get('DB_HOST', 'db')
port = os.environ.get('DB_PORT', '5432')

retries = 30
while retries > 0:
    try:
        conn = psycopg2.connect(
            dbname=db_name,
            user=user,
            password=password,
            host=host,
            port=port
        )
        conn.close()
        print("Connected to PostgreSQL successfully.")
        sys.exit(0)
    except psycopg2.OperationalError as e:
        retries -= 1
        time.sleep(1)

print("Error: Could not connect to PostgreSQL after 30 seconds.")
sys.exit(1)
EOF

echo "Making database migrations..."
python manage.py makemigrations api --noinput

echo "Applying database migrations..."
python manage.py migrate --noinput

echo "Seeding initial database data..."
python manage.py seed_db

echo "Starting server..."
exec "$@"
