#!/bin/sh
set -e

docker rm -f db_thu >/dev/null 2>&1 || true

docker run -d \
  --name db_thu \
  --restart unless-stopped \
  -p 5433:5432 \
  -e POSTGRES_DB=shoplite \
  -e POSTGRES_USER=shoplite \
  -e POSTGRES_PASSWORD=thu123 \
  -v pgdata-thu:/var/lib/postgresql/data \
  postgres:16-alpine
