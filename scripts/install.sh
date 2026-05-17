#!/bin/bash
# =============================================================================
# install.sh — onboarding от нуля до работающего UX-аудита
# =============================================================================
# Проверяет зависимости, ставит чего нет, открывает proxy.market для регистрации,
# создаёт .env из шаблона. Безопасно запускать повторно (idempotent).
# =============================================================================

set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "═══════════════════════════════════════════════════════════"
echo "  UX-Auditor · setup"
echo "═══════════════════════════════════════════════════════════"
echo ""

# ─── 1. Node.js + npm ───────────────────────────────────────────
echo "[1/6] Node.js / npm"
if ! command -v node > /dev/null; then
  echo "  ✗ Node.js не установлен"
  echo "  → brew install node"
  exit 1
fi
NODE_VER=$(node --version)
echo "  ✓ Node ${NODE_VER}"
NPM_VER=$(npm --version)
echo "  ✓ npm ${NPM_VER}"
echo ""

# ─── 2. Playwright CLI ──────────────────────────────────────────
echo "[2/6] @playwright/cli"
if ! command -v playwright-cli > /dev/null; then
  echo "  → npm install -g @playwright/cli@latest"
  npm install -g @playwright/cli@latest
else
  echo "  ✓ playwright-cli $(playwright-cli --version 2>&1 | head -1)"
fi

# Browser
if ! ls ~/Library/Caches/ms-playwright 2>/dev/null | grep -q chromium; then
  echo "  → playwright-cli install-browser chromium"
  playwright-cli install-browser chromium
else
  echo "  ✓ chromium установлен"
fi
echo ""

# ─── 3. Chrome.app ──────────────────────────────────────────────
echo "[3/6] Google Chrome"
if [ ! -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]; then
  echo "  ✗ Chrome не найден в /Applications"
  echo "  → Установи: https://www.google.com/chrome/"
  exit 1
fi
echo "  ✓ Chrome установлен"
echo ""

# ─── 4. mitmproxy ───────────────────────────────────────────────
echo "[4/6] mitmproxy (для прокси-цепочки)"
if ! command -v mitmdump > /dev/null; then
  if ! command -v brew > /dev/null; then
    echo "  ✗ Homebrew не установлен — нужен для mitmproxy"
    echo "  → /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    exit 1
  fi
  echo "  → brew install mitmproxy"
  brew install mitmproxy
else
  echo "  ✓ mitmproxy $(mitmdump --version 2>&1 | head -1 | awk '{print $2}')"
fi
echo ""

# ─── 5. .env ────────────────────────────────────────────────────
echo "[5/6] Конфигурация (.env)"
if [ ! -f .env ]; then
  cp .env.example .env
  echo "  ✓ Создал .env из шаблона"
  echo ""
  echo "  ─ Residential proxy (опционально) ─────────────────────"
  echo "  Если планируешь аудит сайтов с антиботом, нужен"
  echo "  residential-прокси. Провайдеры на выбор:"
  echo ""
  echo "    • Bright Data       — top-tier, дорого ($500+/мес)"
  echo "    • Smartproxy        — средний tier, гибкие тарифы"
  echo "    • Oxylabs           — enterprise"
  echo "    • ProxyMesh         — простой API"
  echo "    • proxy.market      — микро-тарифы (РФ-локации)"
  echo ""
  echo "  Тип: residential или ISP (не datacenter)."
  echo "  Объём: 100-500 МБ хватает на разовый аудит 3-5 продуктов."
  echo ""
  echo "  После покупки впиши host, port, user, pass в .env"
  echo "  Если аудитишь только сайты без антибота — пропусти этот шаг."
  echo "  ────────────────────────────────────────────────────────"
else
  source .env
  if [ -z "$PROXY_USER" ] || [ -z "$PROXY_PASS" ]; then
    echo "  ⚠ .env есть, но PROXY_USER или PROXY_PASS пустые"
    echo "  → для сайтов с антиботом впиши параметры residential-прокси"
    echo "  → для открытых сайтов это не требуется"
  else
    echo "  ✓ .env заполнен (с прокси)"
  fi
fi
echo ""

# ─── 6. Папки ───────────────────────────────────────────────────
echo "[6/6] Структура папок"
mkdir -p reports cookies
echo "  ✓ reports/, cookies/ готовы"
echo ""

echo "═══════════════════════════════════════════════════════════"
echo "  Setup завершён"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "Дальше:"
echo "  1. Заполни PROXY_USER и PROXY_PASS в .env (если ещё нет)"
echo "  2. Запусти Chrome:        bash scripts/cdp-launch.sh"
echo "  3. Прогон сайта:           bash scripts/run-with-cdp.sh <site> <url>"
echo "  4. Когда закончил:         bash scripts/cdp-stop.sh"
echo ""
echo "Или используй скилл /ux-audit прямо в Claude Code."
