#!/bin/bash
# ============================================================
# run-with-cdp.sh
# Подключается к работающему Chrome через CDP, опционально
# подгружает сохранённые cookies, переходит на URL, делает
# snapshot + screenshot.
#
# Usage: bash scripts/run-with-cdp.sh <site> <url>
# Example: bash scripts/run-with-cdp.sh yandex-market https://market.yandex.ru
# ============================================================

set -e

SITE="$1"
URL="$2"
DEBUG_PORT="${UX_AUDIT_CDP_PORT:-9222}"

if [ -z "$SITE" ] || [ -z "$URL" ]; then
  echo "Usage: $0 <site-name> <url>"
  echo "Example: $0 yandex-market https://market.yandex.ru"
  exit 1
fi

# Корень проекта = parent от scripts/
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COOKIES_FILE="${ROOT}/cookies/${SITE}.json"
REPORT_DIR="${ROOT}/reports/$(date +%Y-%m-%d)-${SITE}"
SCREENSHOTS="${REPORT_DIR}/screenshots"

mkdir -p "${SCREENSHOTS}" "${ROOT}/cookies"

# Проверка что Chrome жив
if ! lsof -i :${DEBUG_PORT} > /dev/null 2>&1; then
  echo "✗ Chrome не запущен на порту ${DEBUG_PORT}"
  echo "  Сначала: bash scripts/cdp-launch.sh"
  exit 1
fi

echo "→ Attach к Chrome через CDP (port ${DEBUG_PORT})"
playwright-cli attach --cdp=http://localhost:${DEBUG_PORT} > /dev/null

# Загрузка cookies если есть
if [ -f "${COOKIES_FILE}" ]; then
  echo "→ Загружаю сохранённые cookies для ${SITE}"
  playwright-cli state-load "${COOKIES_FILE}" > /dev/null
fi

echo "→ Goto ${URL}"
playwright-cli goto "${URL}" > /dev/null

# Ждём загрузки контента
sleep 2

echo "→ Скриншот"
playwright-cli screenshot --filename="${SCREENSHOTS}/00-landing.png" > /dev/null

# Сохраняем cookies после загрузки (если сайт выдал новые)
playwright-cli state-save "${COOKIES_FILE}" > /dev/null
echo "✓ Cookies обновлены в ${COOKIES_FILE}"

echo "✓ Готово. Скрины: ${SCREENSHOTS}"

# Detach — оставляем Chrome работать
playwright-cli detach > /dev/null 2>&1 || true
