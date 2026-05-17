#!/bin/bash
# =============================================================================
# start-proxy-chain.sh — поднимает mitmproxy между Chrome и residential proxy
# =============================================================================
# Зачем: Chrome не умеет inline-auth для прокси (user:pass@host).
# Решение: mitmproxy слушает 127.0.0.1:8888, аутентифицируется в residential
# proxy и пробрасывает трафик. Chrome подключается к 127.0.0.1 без auth.
#
# Idempotent: повторный запуск не плодит процессы.
# =============================================================================

set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [ ! -f .env ]; then
  echo "✗ .env не найден. Запусти: bash scripts/install.sh"
  exit 1
fi

source .env

if [ -z "$PROXY_USER" ] || [ -z "$PROXY_PASS" ]; then
  echo "✗ В .env пустые PROXY_USER или PROXY_PASS"
  echo "  Купи прокси на proxy.market и впиши креды"
  exit 1
fi

PROXY_HOST="${PROXY_HOST:-pool.proxy.market}"
PROXY_PORT="${PROXY_PORT:-10000}"
MITM_PORT="${UX_AUDIT_MITM_PORT:-8888}"

# Уже работает?
if lsof -i :${MITM_PORT} > /dev/null 2>&1; then
  echo "✓ mitmproxy уже запущен на порту ${MITM_PORT}"
  exit 0
fi

echo "→ Запускаю mitmproxy"
echo "  Listen:   127.0.0.1:${MITM_PORT}"
echo "  Upstream: http://${PROXY_HOST}:${PROXY_PORT}"
echo ""

mitmdump \
  --mode "upstream:http://${PROXY_HOST}:${PROXY_PORT}" \
  --set upstream_auth="${PROXY_USER}:${PROXY_PASS}" \
  --listen-host 127.0.0.1 \
  --listen-port "${MITM_PORT}" \
  --ignore-hosts '.*' \
  > /tmp/ux-audit-mitm.log 2>&1 &

MITM_PID=$!
echo "$MITM_PID" > /tmp/ux-audit-mitm.pid

# Ждём пока поднимется
for i in 1 2 3 4 5; do
  if lsof -i :${MITM_PORT} > /dev/null 2>&1; then
    echo "✓ mitmproxy запущен (PID ${MITM_PID})"
    echo ""
    echo "Тест цепочки:"
    sleep 1
    IP=$(curl -s -x http://127.0.0.1:${MITM_PORT} --max-time 10 "https://api.ipify.org" 2>/dev/null || echo "FAIL")
    echo "  Внешний IP: ${IP}"
    exit 0
  fi
  sleep 0.5
done

echo "✗ mitmproxy не открыл порт ${MITM_PORT} за 3 сек"
echo "  Лог: /tmp/ux-audit-mitm.log"
exit 1
