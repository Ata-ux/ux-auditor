# UX-аудит маркетплейсов РФ — путь покупки

**17 мая 2026 · Yandex Market · Wildberries · Ozon**

Сценарий: поиск «AirPods Pro 2» → товар → корзина → checkout.
Метод: Playwright CLI + CDP attach к Chrome через РФ residential proxy.
Покрытие: 14 экранов, 14 UX-наблюдений.

---

## Главный вывод

Все три маркетплейса требуют логин для checkout, но реализуют это по-разному:

- **Yandex Market** — самый прозрачный: открытый `passport.yandex.ru` с формой логина. Но корзина скрыта от анонимов целиком.
- **Wildberries** — самый запутанный: показывает корзину анонимам, но молча отказывается добавлять товар без логина (silent fail, никакого error message).
- **Ozon** — самый агрессивный по антиботу: slider-CAPTCHA на товарной странице блокирует не только ботов, но и любого пользователя с подозрительным fingerprint.

---

## Сравнительная матрица

| Критерий | Yandex | WB | Ozon |
|---|---|---|---|
| Антибот для гостей | B (Chrome пропускает) | B (аналогично) | D (CAPTCHA даже с residential) |
| Поиск товара | B (правит опечатки) | A (чистый search URL) | A (категория + бренд) |
| Карточка товара | **D** (редирект на категорию) | A (открывается) | — (CAPTCHA) |
| Add to cart анонимом | B (toast «добавлен») | **D** (silent fail) | — |
| Просмотр корзины анонимом | **D** (forced login) | A (доступна) | — |
| Прозрачность рекламы | C (sponsored в URL) | C (WB Bank pop-up) | A («Реклама» помечена) |
| Когнитивная нагрузка хедера | B (умеренная) | D (30+ категорий + лотерея) | B (умеренная) |
| Title в SPA | B (частично обновляется) | D (вообще не меняется) | A (корректно) |

---

## Топ-5 находок

### 1. Yandex Market — Карточка ведёт на категорию (major)

Click на конкретную модель `AirPods Pro 2 USB-C MTJV3` (URL: `/card/.../103174645689`) → открывается **listing категории «Проводные наушники Apple»**, не детальная карточка. Title не совпадает с URL.

**Эвристика:** Nielsen #2 (Match with real world) + Jakob's Law нарушены.

**Рекомендация:** показывать 404 если карточка удалена, или редирект на точно подходящую категорию.

### 2. Yandex Market — Forced auth для cart (major)

`/my/cart` редиректит на `passport.yandex.ru/pwl-yandex/auth/add`. Корзина не видна анонимам никаким образом. Дополнительно: на форме входа `radio "Телефон" [checked]` — телефон предвыбран как метод авторизации.

**Pattern:** `forced_registration` + `preselection` (телефон для сбора более ценного PII).

**Рекомендация:** показывать корзину с предложением «войти, чтобы сохранить между устройствами». Не предвыбирать метод входа.

### 3. Wildberries — Silent fail на add to cart (critical)

Click «В корзину» на странице товара не приводит ни к чему: кнопка не меняется, счётчик не обновляется, корзина пуста. Никакой обратной связи.

**Эвристика:** Nielsen #9 (Help users recognize errors) нарушена.

**Рекомендация:** модал «войдите чтобы сохранить в корзине», или guest cart в LocalStorage с переносом после логина (стандарт).

### 4. Wildberries — Pop-up «Карта WB Банка» без согласия (major)

Автоматически открывается вкладка с URL `wb-bank.ru/card?entry_point=wb_main_pop_up`. Пользователь не нажимал никаких баннеров.

**Pattern:** `aggressive_promotion`. **Юридический риск:** ФЗ «О рекламе» ст. 19.

**Рекомендация:** pop-up только по action пользователя.

### 5. Ozon — Slider-CAPTCHA на товарной странице (critical)

При открытии URL товара показывается slider-puzzle CAPTCHA «Сопоставьте пазл, двигая ползунок». Это не на checkout, не на login — а на просмотре товара. Блокирует пользователей с любым «нестандартным» fingerprint.

**Рекомендация:** объяснить причину CAPTCHA, дать ссылку на support при повторных срабатываниях.

---

## Что украсть (3 wins)

1. **Wildberries** — корзина видна без логина. Снижает барьер входа в funnel.
2. **Ozon** — метка «Реклама» открыто видна рядом с sponsored товарами. Yandex и WB прячут это в URL `sponsored=1`.
3. **Yandex Market** — search правит опечатки автоматически (`AiPods` → `AirPods`).

## Что избегать (5 fails)

1. **Yandex** — карточка ведёт на категорию (mismatch URL/content)
2. **Yandex** — forced auth для корзины + preselection телефона
3. **WB** — silent fail на главном e-com flow (add to cart)
4. **WB** — unsolicited WB Bank pop-up в новой вкладке
5. **Ozon** — CAPTCHA на основном просмотре товара

---

## Методология

- **Сбор:** Playwright CLI + CDP attach к Chrome через residential РФ proxy (pool.proxy.market)
- **Анализ:** Nielsen 10 heuristics + Brignull dark patterns taxonomy + UX laws (Jakob's, Hick's)
- **Артефакты:** 14 скриншотов, snapshots, actions log в `screenshots/`
- **Ограничения:** Ozon частично заблокирован CAPTCHA, не дошли до карточки товара и корзины. Только главная и search results

---

*Сгенерировано UX-Auditor v0.1 · скилл для Claude Code*
*Репозиторий: `ux-auditor/`*
