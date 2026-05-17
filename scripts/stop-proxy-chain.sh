#!/bin/bash
# =============================================================================
# stop-proxy-chain.sh — останавливает mitmproxy
# =============================================================================

set -e

MITM_PORT="${UX_AUDIT_MITM_PORT:-8888}"

PID=$(lsof -ti :${MITM_PORT} 2>/dev/null)

if [ -z "$PID" ]; then
  echo "✓ mitmproxy на порту ${MITM_PORT} не запущен"
  exit 0
fi

kill -TERM ${PID} 2>/dev/null || true
sleep 1
if lsof -i :${MITM_PORT} > /dev/null 2>&1; then
  kill -9 ${PID} 2>/dev/null || true
fi

rm -f /tmp/ux-audit-mitm.pid
echo "✓ mitmproxy остановлен"
