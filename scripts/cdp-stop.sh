#!/bin/bash
# ============================================================
# cdp-stop.sh
# Останавливает изолированный Chrome который мы запускали через
# cdp-launch.sh. Профиль (cookies, localStorage) сохраняется.
# ============================================================

DEBUG_PORT="${UX_AUDIT_CDP_PORT:-9222}"

PID=$(lsof -ti :${DEBUG_PORT} 2>/dev/null)

if [ -z "$PID" ]; then
  echo "✓ Chrome на порту ${DEBUG_PORT} не запущен"
  exit 0
fi

echo "→ Останавливаю Chrome (PID ${PID})"
kill -TERM ${PID} 2>/dev/null || true
sleep 1
# Если не отработал TERM — пробуем KILL
if lsof -i :${DEBUG_PORT} > /dev/null 2>&1; then
  kill -9 ${PID} 2>/dev/null || true
fi

echo "✓ Chrome остановлен. Профиль сохранён в ~/.cache/ux-auditor-chrome"
