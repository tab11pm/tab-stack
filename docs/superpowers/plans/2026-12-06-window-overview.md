# Обзор окон — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** четыре пальца вверх разводят настоящие окна рабочего стола по экрану, клик переключает на окно.

**Architecture:** новый модуль композитора `overview.ts` держит ход жеста (0…1) и целевые места окон и отдаёт каждому окну трансформацию через проп `transform` у `<ManagedWindow>`. Оболочка получает места окон рассылкой `overview.changed` и кладёт поверх прозрачный слой, который ловит клик и Esc. Модуль не знает про оконный менеджер: окна, свободную область и активацию ему даёт `index.tsx`.

**Tech Stack:** TypeScript/TSX (конфиг ShojiWM, сигналы `shoji_wm`), QML (Quickshell, Qt 6), Node `assert` для проверок.

**Spec:** `docs/superpowers/specs/2026-12-06-window-overview-design.md`

## Global Constraints

- Трёхпальцевые жесты не меняются: `HYBRID_WINDOW_MANAGER.onGestureSwipe` получает те же события, что и раньше.
- При ходе 0 трансформация окна единичная.
- Слой оболочки закрывается сам, если композитор перестал отвечать (обрыв сокета) или окон нет.
- `window-manager.ts` не правится.
- Установку на живой стол делает пользователь скриптом `dotfiles/scripts/deploy-window-overview.sh`.

## Review Focus

- Пустой рабочий стол: жест не должен открывать невидимый слой, перехватывающий ввод.
- Клик по уже активному окну: `activateWindowById` для активного окна сворачивает его, поэтому активное окно не активируется повторно.
- Жест, прерванный на середине или отменённый (`cancel`): окна возвращаются туда, где были до жеста.
- Окно открылось или закрылось при открытом обзоре: места пересчитываются; сменился рабочий стол — обзор закрывается.
- Перезагрузка конфига композитора при открытом обзоре: слой оболочки не остаётся висеть.

---

### Task 1: модуль композитора

**Files:**
- Create: `dotfiles/config/shojiwm/src/overview.ts`
- Test: `dotfiles/scripts/check-overview.mjs`

**Interfaces (produces):**
- `layoutOverview(windows: readonly OverviewRect[], area: OverviewRect): OverviewRect[]` — места по индексам входа.
- `registerOverview(ipc: IpcServer, host: OverviewHost): void` — команды `overview.get`, `overview.close { windowId? }`, `overview.toggle`; рассылка `overview.changed { open, slots }`.
- `overviewGestureSwipe(event: GestureSwipeEvent): void`
- `overviewTransform(windowId: string, rect: () => OverviewRect)` — сигнал `{ scale, translateX, translateY }`.
- `closeOverview(windowId?: string): void`, `syncOverview(): void`
- `OverviewHost { windows(): OverviewWindow[]; area(monitor): OverviewRect | null; workspaces(): string; activate(windowId): void }`

Значения: 4 пальца, полный ход 300 px, доводка 220 мс, порог скорости 900 (как у жеста рабочих столов), отступ 48, зазор 28.

- [ ] Проверка `check-overview.mjs`: раскладка для 1, 2, 5, 12 окон (внутри области, без пересечений, масштаб ≤ 1, порядок слева направо); жест вверх открывает, короткий возвращает, быстрый открывает, вниз закрывает, `cancel` возвращает; пустой стол не открывается; клик по активному окну не активирует его; три пальца закрывают обзор; смена стола закрывает, закрытие окна пересчитывает.
- [ ] Модуль, проверка проходит.

### Task 2: подключение в `index.tsx`

**Files:**
- Modify: `dotfiles/config/shojiwm/src/index.tsx` (импорт, шапка IPC, `registerOverview`, `broadcastWorkspaces`, `onGestureSwipe`, `onOutputChange`, три `<ManagedWindow>`: полноэкранная, CSD, SSD)

- [ ] `registerOverview` с окнами активных столов (не свёрнутые, не PiP, не MateEngine, не уведомления Steam).
- [ ] Проверка типов Deno против установленного `shoji_wm`: новых ошибок нет.

### Task 3: слой оболочки

**Files:**
- Create: `dotfiles/config/shoji-shell/Overview.qml` (синглтон: сокет, `open`, `slots`, `close(windowId)`)
- Create: `dotfiles/config/shoji-shell/WindowOverview.qml` (слой Overlay на экран)
- Modify: `dotfiles/config/shoji-shell/qmldir`, `dotfiles/config/shoji-shell/shell.qml`

- [ ] `qmllint` без новых предупреждений; состояние синглтона покрыто в `check-overview.mjs` (закрытие локально до ответа композитора).

### Task 4: установка и документация

**Files:**
- Create: `dotfiles/scripts/deploy-window-overview.sh` (по образцу `deploy-widget-groups.sh`: заменяет файл, только если он совпадает с базовой версией; резервная копия)
- Modify: `dotfiles/docs/configuration.md`, статус в спецификации

- [ ] Пользователь ставит и проверяет на живом столе по списку из спецификации.
