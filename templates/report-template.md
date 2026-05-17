# UX-аудит · {{PRODUCT_NAME}}

**{{DATE}} · цель: {{GOAL}}**

Сценарий: {{SCENARIO_DESCRIPTION}}.
Метод: Playwright CLI {{+ CDP attach через residential proxy если применимо}}.
Покрытие: {{N}} экранов, {{M}} UX-наблюдений.

---

## Главный вывод

{{ONE-LINE_VERDICT}}

---

## Сравнительная матрица

{{Если N продуктов — таблица критерии × продукты с оценками A/B/C/D}}

| Критерий | {{Product 1}} | {{Product 2}} | {{Product 3}} |
|---|---|---|---|
| ... | ... | ... | ... |

---

## Топ-N находок

### 1. {{Заголовок находки}} ({{severity}})

{{Описание что нашли, дословные цитаты с экрана}}

**Эвристика:** {{Nielsen # / Brignull pattern / UX law}}

**Рекомендация:** {{Конкретное действие}}

---

## Что украсть (wins)

1. **{{Продукт}}** — {{что хорошо сделали}}

## Что избегать (fails)

1. **{{Продукт}}** — {{что плохо}}

---

## Методология

- **Сбор:** Playwright CLI + CDP attach к Chrome через residential proxy (если применимо)
- **Анализ:** Nielsen 10 heuristics + Brignull dark patterns taxonomy + UX laws + WCAG 2.2
- **Артефакты:** {{N}} скриншотов, snapshots, actions log в `screenshots/`
- **Ограничения:** {{если что-то не удалось пройти — указать}}

---

*Сгенерировано UX-Auditor · скилл для Claude Code*
