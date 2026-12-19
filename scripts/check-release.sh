#!/usr/bin/env bash
set -euo pipefail

APP_URL=${1:?Передайте URL приложения, например: make check APP_URL=https://example.com}
TARGET_URL="${APP_URL%/}/login"

for attempt in $(seq 1 12); do
  if status=$(curl --fail --silent --show-error \
    --connect-timeout 3 --max-time 5 --proto '=http,https' \
    --output /dev/null --write-out '%{http_code}' "$TARGET_URL") &&
    [[ "$status" == 200 ]]; then
    printf 'Ресурс %s доступен, HTTP 200\n' "$TARGET_URL"
    exit 0
  fi
  printf 'Проверка %s/12 не пройдена\n' "$attempt" >&2
  if [[ "$attempt" -lt 12 ]]; then
    sleep 5
  fi
done

printf 'Ресурс %s недоступен\n' "$TARGET_URL" >&2
exit 1