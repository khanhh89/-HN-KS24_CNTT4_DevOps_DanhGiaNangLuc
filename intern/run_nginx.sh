#!/bin/sh
set -e

docker rm -f web_ao >/dev/null 2>&1 || true

docker run -d \
  --name web_ao \
  --restart unless-stopped \
  -p 8081:80 \
  -v "$(pwd)/intern/site:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
