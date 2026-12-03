# Группы виджетов — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** несколько виджетов в одном месте экрана с полоской вкладок; группы создаются в окне «Раскладки и виджеты».

**Architecture:** у расположения виджета в своей раскладке появляется необязательное поле `group`. Вся логика данных — чистые функции в `WidgetLayoutState.js`. На экране `WidgetLayouts.enabledOn()` начинает учитывать активного члена группы, поэтому существующие загрузчики и окно Hermes прячут неактивных без собственных правок.

**Tech Stack:** QML (Quickshell, Qt 6), чистый JS для данных, Node `assert` для проверок.

**Spec:** `docs/superpowers/specs/2026-12-03-widget-groups-design.md`

## Global Constraints

- Версия файла раскладок остаётся 2; файл без групп читается без изменений.
- Группы только в раскладках режима `custom`; пресет с `group` отклоняется.
- Идентификатор группы: `g1`…`g99`. Не больше 6 групп в раскладке (запас полосок в маске ввода).
- Неактивный член группы выгружен (`Loader.active: false`). Hermes только скрыт.
- Ширина члена группы = самый широкий член по каталогу; «Котик» и Hermes сохраняют свою.
- Оформление полоски: `WidgetSurface`, `UiText`, цвета `Theme`, без эмодзи.
- Тексты интерфейса на русском. Установленную копию в `~/.config` не трогать из песочницы.

## Review Focus

- Активная вкладка указывает на виджет с выключенной интеграцией или убранный из группы → показывается первый доступный член.
- Группа на неподключённом втором мониторе → нет ни виджетов, ни полоски, без ошибок.
- В файле члены группы стоят в разных местах → при чтении выравниваются по первому.
- Старый файл без групп → результат `validate` совпадает с прежним.
- Седьмая группа → отказ с понятным сообщением, раскладка не меняется.

---

### Task 1: данные групп

**Files:**
- Modify: `dotfiles/config/shoji-shell/WidgetLayoutState.js`
- Modify: `dotfiles/config/shoji-shell/WidgetLibraryState.js` (`cleanLayout`)
- Test: `dotfiles/scripts/check-widget-layouts.mjs`

**Interfaces — Produces (все в `WidgetLayoutState.js`):**
- `maxGroups = 6`, `fixedWidth = ["neko", "hermes"]`
- `validGroup(value) -> bool`
- `groupIds(widgets) -> string[]` — группы в порядке появления
- `members(widgets, id) -> string[]` — члены группы виджета, для одиночного `[id]`
- `alignGroups(widgets) -> widgets` — каждый член встаёт на место первого
- `newGroup(widgets) -> string` — первый свободный `gN`
- `setGroup(document, id, group|null) -> document` — войти (берёт место группы, встаёт последним) или выйти
- `groupWidth(widgets, id) -> number`
- `place()` двигает всех членов и не меняет состав группы; `cleanPlacement()` сохраняет корректный `group`

- [ ] Дописать в `check-widget-layouts.mjs` проверки: вход в группу берёт место хозяина; `place` двигает обоих; выход убирает `group`; `groupWidth` для `hermes`+`ticktick-add` = 480 у задачи и 480 у Hermes, `neko` в группе = 210; запись/чтение сохраняет `group`; `group: "x"` отклоняется; члены в разных местах выравниваются; пресет с `group` отклоняется; седьмая группа отклоняется; документ без групп после `validate` равен прежнему.
- [ ] Запустить `node dotfiles/scripts/check-widget-layouts.mjs` — падает на отсутствующей `setGroup`.
- [ ] Реализовать функции; в `cleanLayout` вызвать `alignGroups` и отклонить `group` у пресета.
- [ ] Запустить снова — проходит; `node dotfiles/scripts/check-desktop-sync.mjs` проходит.

### Task 2: экран

**Files:**
- Modify: `dotfiles/config/shoji-shell/WidgetLayouts.qml`
- Modify: `dotfiles/config/shoji-shell/WidgetWaveLoader.qml`
- Create: `dotfiles/config/shoji-shell/WidgetGroupTabs.qml`
- Modify: `dotfiles/config/shoji-shell/WallpaperScreen.qml`, `qmldir`

**Interfaces — Produces (`WidgetLayouts`):**
- `property var activeMembers` — ключ `"<id раскладки>/<группа>"` → id виджета, только в памяти
- `groupMembers(id, layoutId) -> string[]` — доступные (`Settings.enabled`) члены группы; `[]` для одиночного
- `activeMember(id, layoutId) -> string`, `activate(id, layoutId)`
- `groupWidth(id, layoutId) -> number` — 0, если доступных членов меньше двух
- `groupsOn(output, layoutId) -> [{ key, layoutId, members, active, placement, height }]` — только группы с двумя и более доступными членами
- `enabledOn()` дополнительно требует `activeMember(id) === id`

- [ ] `WidgetLayouts.qml`: функции выше.
- [ ] `WidgetWaveLoader.qml`: `width` = ширина группы или собственная; короткое появление (160 мс) при загрузке члена группы вне волны.
- [ ] `WidgetGroupTabs.qml`: свойства `output`, `group`, `transition`. Вкладка — название из каталога; клик и колёсико зовут `WidgetLayouts.activate`. Позиция: по горизонтали та же привязка, что у группы; `vertical: "bottom"` — под группой, иначе над ней (для `center` — над самым высоким членом по каталогу); зазор 6, не выходит за экран. Скрыта без группы, во время волны и `LiveWallpapers.busy`.
- [ ] `WallpaperScreen.qml`: шесть экземпляров `WidgetGroupTabs` и шесть `Region` в маске окна виджетов.
- [ ] `qmllint` на изменённых файлах: нет ошибок уровня error.

### Task 3: окно «Раскладки и виджеты»

**Files:**
- Modify: `dotfiles/config/shoji-shell/WidgetLayoutEditor.qml`, `WidgetLayoutCanvas.qml`

- [ ] Редактор: строка «Группа» (`ComboBox`: «Без группы», «Группа N · члены», «Новая группа» пока групп меньше шести) → `LayoutState.setGroup`; ошибки в `root.error`.
- [ ] Каталог: подпись «Группа N» у члена группы.
- [ ] Схема: `sizeFor` берёт ширину из `LayoutState.groupWidth`.
- [ ] `qmllint` без ошибок.

### Task 4: документация и установка

**Files:**
- Modify: `dotfiles/docs/widgets.md` (раздел «Группы виджетов»)
- Create: `dotfiles/scripts/deploy-widget-groups.sh`

- [ ] Раздел в `widgets.md`: как создать группу, переключение, сон неактивных, исключения по ширине, предел в шесть групп.
- [ ] Скрипт копирует изменённые файлы в `~/.config/shoji-shell`, только если установленные версии совпадают с версиями до правки (иначе отказ).
- [ ] `graphify update .`
