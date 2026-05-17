#!/bin/bash
# ============================================================
# save-cookies.sh
# Сохраняет текущий state (cookies + localStorage + sessionStorage)
# работающего Chrome в cookies/<site>.json
#
# Usage: bash scripts/save-cookies.sh <site-name>
# ============================================================

set -e

SITE="$1"
DEBUG_PORT="${UX_AUDIT_CDP_PORT:-9222}"

if [ -z "$SITE" ]; then
  echo "Usage: $0 <site-name>"
  echo "Example: $0 yandex-market"
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COOKIES_FILE="${ROOT}/cookies/${SITE}.json"
mkdir -p "${ROOT}/cookies"

# Проверка что Chrome жив
if ! lsof -i :${DEBUG_PORT} > /dev/null 2>&1; then
  echo "✗ Chrome не запущен на порту ${DEBUG_PORT}"
  exit 1
fi

# Attach + save state + detach
playwright-cli attach --cdp=http://localhost:${DEBUG_PORT} > /dev/null
playwright-cli state-save "${COOKIES_FILE}" > /dev/null
playwright-cli detach > /dev/null 2>&1 || true

echo "✓ State сохранён: ${COOKIES_FILE}"
echo "  Используй: bash scripts/run-with-cdp.sh ${SITE} <url>"
