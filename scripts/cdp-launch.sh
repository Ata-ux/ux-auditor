#!/bin/bash
# ============================================================
# cdp-launch.sh
# Запускает изолированный Chrome с remote-debugging-port.
# Профиль живёт в ~/.cache/ux-auditor-chrome — не трогает
# твой основной браузер. Cookies между запусками сохраняются.
# ============================================================

set -e

# Загружаем .env если есть (PROXY, PORTS, PROFILE_DIR)
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ -f "${ROOT}/.env" ]; then
  set -a
  source "${ROOT}/.env"
  set +a
fi

PROFILE_DIR="${UX_AUDIT_PROFILE_DIR:-${HOME}/.cache/ux-auditor-chrome}"
DEBUG_PORT="${UX_AUDIT_CDP_PORT:-9222}"
MITM_PORT="${UX_AUDIT_MITM_PORT:-8888}"
CHROME_APP="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# Если есть PROXY_USER/PASS — автоматически направляем через mitmproxy
if [ -n "$PROXY_USER" ] && [ -n "$PROXY_PASS" ] && [ -z "$UX_AUDIT_PROXY" ]; then
  # Проверим что mitmproxy жив; если нет — запустим
  if ! lsof -i :${MITM_PORT} > /dev/null 2>&1; then
    echo "→ Поднимаю прокси-цепочку (mitmproxy)"
    bash "${ROOT}/scripts/start-proxy-chain.sh"
  fi
  UX_AUDIT_PROXY="http://127.0.0.1:${MITM_PORT}"
fi

# Проверка что Chrome.app существует
if [ ! -x "$CHROME_APP" ]; then
  echo "✗ Chrome не найден в /Applications/Google Chrome.app"
  echo "  Установи Chrome или укажи путь через переменную CHROME_APP"
  exit 1
fi

# Проверка что порт свободен
if lsof -i :${DEBUG_PORT} > /dev/null 2>&1; then
  echo "✓ Chrome уже запущен на порту ${DEBUG_PORT}"
  echo "  Endpoint: http://localhost:${DEBUG_PORT}"
  echo "  Подключайся через: playwright-cli attach --cdp=http://localhost:${DEBUG_PORT}"
  exit 0
fi

mkdir -p "${PROFILE_DIR}"

echo "→ Запускаю Chrome"
echo "  Debug port:  ${DEBUG_PORT}"
echo "  Profile dir: ${PROFILE_DIR}"
echo ""

PROXY_ARG=""
if [ -n "${UX_AUDIT_PROXY}" ]; then
  PROXY_ARG="--proxy-server=${UX_AUDIT_PROXY}"
  echo "→ Прокси: ${UX_AUDIT_PROXY}"
fi

"$CHROME_APP" \
  --remote-debugging-port=${DEBUG_PORT} \
  --user-data-dir="${PROFILE_DIR}" \
  --no-first-run \
  --no-default-browser-check \
  --disable-features=ChromeWhatsNewUI \
  ${PROXY_ARG} \
  > /dev/null 2>&1 &

CHROME_PID=$!

# Ждём пока порт откроется (Chrome ~1-3 сек на запуск)
for i in 1 2 3 4 5 6 7 8 9 10; do
  if lsof -i :${DEBUG_PORT} > /dev/null 2>&1; then
    echo "✓ Chrome запущен (PID ${CHROME_PID})"
    echo "✓ Debug endpoint: http://localhost:${DEBUG_PORT}"
    echo ""
    echo "Дальнейшие действия:"
    echo "  1. В открывшемся Chrome открой сайт (если нужно — пройди капчу / залогинься)"
    echo "  2. Запусти прогон: bash scripts/run-with-cdp.sh <site> <url>"
    echo "  3. Когда закончишь — закрой Chrome или: bash scripts/cdp-stop.sh"
    exit 0
  fi
  sleep 0.5
done

echo "✗ Chrome не открыл debug-порт за 5 сек"
exit 1
