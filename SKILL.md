---
name: ux-audit
description: |
  Автоматический UX-аудит и регрессионное тестирование цифровых продуктов через Playwright CLI.
  Открывает продукт в браузере, проходит по сценариям (логин, поиск, корзина, checkout), собирает
  скриншоты + DOM-снимки, и анализирует каждый экран через призму эвристик Нильсена и тёмных
  паттернов Brignull. Output: интерактивный HTML-дашборд + FigJam-доска + Markdown отчёт.
  Использовать когда нужен бенчмарк фичи у N конкурентов, полный UX-аудит одного продукта,
  или регрессионный мониторинг изменений во времени. НЕ для маркетингового анализа конкурентов
  (для этого есть отдельный competitive-analysis скилл).
allowed-tools: Bash(playwright-cli:*) Bash(playwright:*) Bash(open:*) Bash(mkdir:*) Bash(ls:*) Bash(cat:*) Bash(grep:*) Bash(rm:*) Read Write Edit Glob
version: 0.1
---

# UX Auditor

Инструмент для UX-аудита продуктов и конкурентов через автоматизацию браузера.

## Quick start (онбординг с нуля)

```bash
# 1. Установка всех зависимостей + регистрация на proxy.market
bash scripts/install.sh

# 2. Заполни PROXY_USER / PROXY_PASS в .env (после покупки пакета 100 МБ за 49 ₽)

# 3. Запусти прокси-цепочку и Chrome
bash scripts/start-proxy-chain.sh    # mitmproxy с auth из .env
bash scripts/cdp-launch.sh           # изолированный Chrome через mitmproxy

# 4. Прогон сайта
bash scripts/run-with-cdp.sh wildberries https://www.wildberries.ru

# 5. Когда закончил
bash scripts/cdp-stop.sh
bash scripts/stop-proxy-chain.sh
```

`install.sh` сам проверит и поставит: Node.js (если нет — попросит установить), `@playwright/cli`, chromium browser, mitmproxy (через brew). Создаст `.env` из шаблона и откроет страницу регистрации residential-прокси.

## Концепция

**Не маркетинговый анализ конкурентов** — это бенчмарк product UX через реальный проход по продукту как пользователь. Playwright CLI кликается по сайту, собирает скрины и DOM, после чего AI-аналитик с профильным системным промптом разбирает каждую фичу по 10 эвристикам Нильсена + 14 классам тёмных паттернов Brignull.

## Архитектура: два режима

### Mode 1 · Discovery (медленный, для нового сайта)

AI открывает сайт, исследует через snapshot+refs, **попутно собирает стабильные `data-test-id`** и записывает сценарий в `scenarios/<site>-<flow>.yaml`. ~3-5 минут на сайт.

### Mode 2 · Replay (быстрый, для каждого прогона)

Bash прогоняет сценарий по yaml через `playwright-cli` со стабильными селекторами. ~30 секунд на полный флоу. AI включается только для анализа собранных скринов после прогона.

## Структура проекта

```
ux-auditor/
├── SKILL.md                          (этот файл)
├── README.md                         публичная документация
├── .env.example                      шаблон для прокси-кредов
├── .gitignore
├── scripts/
│   ├── install.sh                    онбординг от нуля
│   ├── cdp-launch.sh                 запуск изолированного Chrome
│   ├── cdp-stop.sh                   остановка Chrome
│   ├── start-proxy-chain.sh          mitmproxy с auth из .env
│   ├── stop-proxy-chain.sh
│   ├── save-cookies.sh               state-save для сайта
│   └── run-with-cdp.sh               прогон через CDP attach
├── config/
│   ├── products.example.json         список продуктов с метаданными
│   └── heuristics.md                 Nielsen 10 + Brignull 14 + WCAG + UX laws
├── prompts/
│   └── ux-analyst-system.md          системный промпт UX-аналитика
├── templates/
│   ├── dashboard-mockup.html         референс HTML-отчёта
│   └── report-template.md            шаблон Markdown отчёта
├── examples/
│   └── marketplaces-ru/              реальный пример output
├── cookies/                          state по сайтам (gitignored)
└── reports/                          артефакты прогонов (gitignored)
    └── <YYYY-MM-DD>-<flow>/
        ├── screenshots/
        ├── annotations.json
        ├── index.html                сравнительный дашборд
        └── report.md                 для архива
```

## Workflow прогона

1. Парсятся аргументы: `/ux-audit goal=<flow> products=<site1>,<site2>...`
2. Для каждого сайта:
   - Если `scenarios/<site>-<flow>.yaml` существует → **Replay mode**, прогон сценария за ~30 сек
   - Если нет → **Discovery mode**, AI исследует, в конце пишет yaml
3. После всех сайтов AI-аналитик читает скрины с system prompt → `annotations.json`
4. Генерируются три представления отчёта:
   - HTML-дашборд (Write tool, по структуре `templates/dashboard-mockup.html`)
   - Markdown (для архива и постов @ai_vdel)
   - FigJam-доска (через `figma-remote-mcp`)
5. Открывается HTML, в чат выводится ссылка на FigJam

## Команды Playwright CLI (краткий справочник)

```bash
playwright-cli open URL --browser=chrome              # открыть headed Chrome
playwright-cli snapshot                                # accessibility tree с ref'ами eN
playwright-cli fill '<selector>' "value"               # заполнить поле
playwright-cli click '<selector>'                      # клик
playwright-cli screenshot --filename=path.png          # скрин
playwright-cli tab-select <index>                      # переключить вкладку
playwright-cli --raw eval "<js>"                       # выполнить JS
playwright-cli close                                   # закрыть браузер
```

## Anti-bot · CDP attach mode

Для сайтов с серьёзной защитой (маркетплейсы, банки, авиа/билеты, классифайды, любой продукт за Cloudflare/Akamai/DataDome) **headless Chrome детектируется антиботом** — 403, каптча, или ban.

**Решение — CDP attach к живому Chrome с persistent cookies.** Один раз пользователь руками открывает сайт и проходит каптчу — после этого cookies живут (от часа до недели в зависимости от сайта), и playwright-cli работает в этом Chrome через DevTools Protocol. Антибот видит реальный fingerprint и не блокирует.

### Workflow CDP-режима

**Шаг 1 — Запустить изолированный Chrome (один раз)**
```bash
bash scripts/cdp-launch.sh
```
Откроется новый Chrome в профиле `~/.cache/ux-auditor-chrome` (не трогает твой основной браузер). Debug-endpoint на `http://localhost:9222`.

**Шаг 2 — Прокликать каптчу / залогиниться (если нужно)**
В этом Chrome открой нужный сайт руками. Проходишь каптчу, логинишься. Cookies теперь живут в этом профиле.

**Шаг 3 — Сохранить state**
```bash
bash scripts/save-cookies.sh yandex-market
```
Создаст `cookies/yandex-market.json` с актуальными cookies + localStorage.

**Шаг 4 — Запустить прогон**
```bash
bash scripts/run-with-cdp.sh yandex-market https://market.yandex.ru/product/...
```
Подключится к Chrome через CDP, загрузит сохранённые cookies, прогонит сценарий. Сайт видит реального пользователя.

**Шаг 5 — Остановить Chrome (когда закончил)**
```bash
bash scripts/cdp-stop.sh
```
Профиль сохранён — в следующий раз cookies подтянутся автоматически.

### Когда обновлять cookies

- Сайт начал требовать каптчу повторно → перезапустить cdp-launch + пройти руками + save-cookies
- Сессия залогинена → cookies живут пока сайт не пометит как expired
- Обычно cookies от Cloudflare/антибота живут 1-7 дней

### Структура файлов CDP-режима

```
ux-auditor/
├── scripts/
│   ├── cdp-launch.sh         запускает изолированный Chrome с debug-портом
│   ├── cdp-stop.sh           останавливает (профиль сохраняется)
│   ├── save-cookies.sh       сохраняет cookies для конкретного сайта
│   └── run-with-cdp.sh       прогон сценария через CDP attach
├── cookies/                  cookies/<site>.json (gitignored)
│   ├── aviasales.json
│   ├── yandex-market.json
│   └── ozon.json
└── ~/.cache/ux-auditor-chrome/  Chrome profile (cookies + localStorage)
```

### Команды Playwright CLI для CDP

```bash
playwright-cli attach --cdp=http://localhost:9222    # подключиться к работающему Chrome
playwright-cli state-save cookies/yandex.json         # сохранить state
playwright-cli state-load cookies/yandex.json         # загрузить state в текущую сессию
playwright-cli detach                                  # отцепиться (Chrome продолжает работать)
playwright-cli cookie-list --domain=yandex.ru         # посмотреть конкретные cookies
```

### Когда CDP не нужен

Для **простых сайтов без антибота** (большинство западных SaaS, документация, открытые e-commerce, Shopify-магазины) — обычный `playwright-cli open URL` работает без всего этого. CDP-режим включаем только когда сайт начал отдавать 403, каптчу или редирект на проверку.

## Формат scenario yaml

```yaml
site: aviasales
flow: baggage
start_url: https://www.aviasales.ru
viewport: { width: 1440, height: 900 }
steps:
  - { fill: '[data-test-id=origin-input]', value: "Москва" }
  - { wait: '[data-test-id=suggested-city-MOW]' }
  - { click: '[data-test-id=suggested-city-MOW]' }
  - { fill: '[data-test-id=destination-input]', value: "Стамбул" }
  - { wait: '[data-test-id=suggested-city-IST]' }
  - { click: '[data-test-id=suggested-city-IST]' }
  - { click: '[data-test-id=start-date-field]' }
  - { click: 'button[aria-label*="31 мая 2026"]' }
  - { screenshot: "03-form-filled" }
  - { click: '[data-test-id=submit-button]' }
  - { tab-select: 1 }                          # пропускаем Островок (dark pattern документируется)
  - { wait-for: results-loaded }
  - { screenshot: "04-results" }
```

## Что НЕ входит в скилл (MVP scope)

- Авторизация на сайтах (для багажа на авиа не нужна)
- Реальная оплата (останавливаемся на checkout, до банковского шлюза)
- Регистрация через temp-mail и sms-activate (отдельный модуль на будущее)
- Сравнение версий продукта между прогонами (regression — следующая итерация)
