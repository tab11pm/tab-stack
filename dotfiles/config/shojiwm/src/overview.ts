import {
  animationVariable,
  computed,
  createAnimationController,
  markManagedWindowDirty,
  signal,
  type GestureSwipeEvent,
} from "shoji_wm";
import type { IpcServer } from "shoji_wm/ipc";

// ---------------------------------------------------------------------------
// Window overview: a four-finger swipe up flies the real windows of every
// workspace into rows, so every window is visible at once. The windows are
// only transformed on the GPU; clients keep their size. The shell draws a
// transparent layer above them that catches the click (WindowOverview.qml).
//   overview.get      -> OverviewState                       (request/response)
//   overview.close    { windowId?: string }                  (command)
//   overview.toggle                                          (command)
//   overview.changed  -> OverviewState                       (broadcast)
// ---------------------------------------------------------------------------

export interface OverviewRect {
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface OverviewWindow extends OverviewRect {
  id: string;
  monitor: string;
  workspace: number;
  title: string;
  focused: boolean;
}

/** What the overview needs from the window manager; supplied by index.tsx. */
export interface OverviewHost {
  /** Windows that take part: every workspace of every monitor, not minimized. */
  windows(): OverviewWindow[];
  /** Usable area of a monitor in global logical pixels. */
  area(monitor: string): OverviewRect | null;
  /** Changes whenever any monitor switches workspace. */
  workspaces(): string;
  activate(windowId: string): void;
}

interface OverviewSlot extends OverviewRect {
  windowId: string;
  monitor: string;
  title: string;
}

const OVERVIEW_GESTURE_FINGERS = 4;
// Finger travel (logical px) from closed to fully open.
const OVERVIEW_GESTURE_TRAVEL_PX = 300;
// Same flick threshold as the workspace gesture.
const OVERVIEW_GESTURE_VELOCITY_THRESHOLD = 900;
const OVERVIEW_SETTLE_DURATION = 220;
const OVERVIEW_PADDING = 48;
const OVERVIEW_GAP = 28;

const PROGRESS = animationVariable("overview.progress");
const slots = signal<Map<string, OverviewSlot>>(new Map());
const animation = createAnimationController(() => {
  for (const windowId of slots.peek().keys()) markManagedWindowDirty(windowId);
});
const progress = animation.variable(PROGRESS);
const IDENTITY = { scale: 1, translateX: 0, translateY: 0 };

let host: OverviewHost | null = null;
let ipc: IpcServer | null = null;
let opened = false;
let workspaces = "";
// Progress at the moment the fingers landed; null outside a gesture.
let gestureBase: number | null = null;

function easeOut(t: number): number {
  return 1 - (1 - t) ** 3;
}

/**
 * Rows of windows inside `area`: workspace by workspace, left-to-right order
 * and aspect ratios kept, nothing overlaps, nothing is scaled up. Returns one
 * rect per input window.
 */
export function layoutOverview(
  windows: readonly (OverviewRect & { workspace?: number })[],
  area: OverviewRect,
): OverviewRect[] {
  const box = {
    x: area.x + OVERVIEW_PADDING,
    y: area.y + OVERVIEW_PADDING,
    width: Math.max(1, area.width - OVERVIEW_PADDING * 2),
    height: Math.max(1, area.height - OVERVIEW_PADDING * 2),
  };
  const order = windows
    .map((_, index) => index)
    .sort((a, b) => (windows[a].workspace ?? 0) - (windows[b].workspace ?? 0)
      || windows[a].x - windows[b].x || windows[a].y - windows[b].y);

  let best: { scale: number; rows: number[][]; rowHeight: number } | null = null;
  for (let count = 1; count <= order.length; count++) {
    const perRow = Math.ceil(order.length / count);
    const rows: number[][] = [];
    for (let i = 0; i < order.length; i += perRow) rows.push(order.slice(i, i + perRow));
    const rowHeight = (box.height - OVERVIEW_GAP * (count - 1)) / count;
    let scale = 1;
    for (const row of rows) {
      const tallest = Math.max(...row.map((i) => Math.max(1, windows[i].height)));
      const total = row.reduce((sum, i) => sum + Math.max(1, windows[i].width), 0);
      scale = Math.min(
        scale,
        rowHeight / tallest,
        (box.width - OVERVIEW_GAP * (row.length - 1)) / total,
      );
    }
    if (best === null || scale > best.scale + 1e-6) best = { scale, rows, rowHeight };
  }

  const rects: OverviewRect[] = [];
  if (best === null || best.scale <= 0) return rects;
  const { scale, rows, rowHeight } = best;
  const blockHeight = rows.length * rowHeight + OVERVIEW_GAP * (rows.length - 1);
  rows.forEach((row, rowIndex) => {
    const total = row.reduce((sum, i) => sum + windows[i].width * scale, 0)
      + OVERVIEW_GAP * (row.length - 1);
    const top = box.y + (box.height - blockHeight) / 2 + rowIndex * (rowHeight + OVERVIEW_GAP);
    let left = box.x + (box.width - total) / 2;
    for (const i of row) {
      const width = windows[i].width * scale;
      const height = windows[i].height * scale;
      rects[i] = { x: left, y: top + (rowHeight - height) / 2, width, height };
      left += width + OVERVIEW_GAP;
    }
  });
  return rects;
}

function arrange(): void {
  if (!host) return;
  const byMonitor = new Map<string, OverviewWindow[]>();
  for (const window of host.windows()) {
    const list = byMonitor.get(window.monitor);
    if (list) list.push(window);
    else byMonitor.set(window.monitor, [window]);
  }
  const next = new Map<string, OverviewSlot>();
  for (const [monitor, list] of byMonitor) {
    const area = host.area(monitor);
    if (!area) continue;
    layoutOverview(list, area).forEach((rect, i) => {
      next.set(list[i].id, { ...rect, windowId: list[i].id, monitor, title: list[i].title });
    });
  }
  slots.value = next;
  workspaces = host.workspaces();
}

function state(): { open: boolean; slots: OverviewSlot[] } {
  return { open: opened, slots: opened ? [...slots.peek().values()] : [] };
}

function settle(open: boolean): void {
  // An empty overview would be an invisible layer that swallows input.
  opened = open && slots.peek().size > 0;
  gestureBase = null;
  animation.start(PROGRESS, {
    to: opened ? 1 : 0,
    duration: OVERVIEW_SETTLE_DURATION,
    easing: easeOut,
  });
  ipc?.broadcast("overview.changed", state());
}

export function overviewGestureSwipe(event: GestureSwipeEvent): void {
  if (event.fingers !== OVERVIEW_GESTURE_FINGERS) {
    // Another gesture (workspaces) takes over the same windows.
    if (event.phase === "begin" && opened) settle(false);
    return;
  }
  if (event.phase === "begin") {
    if (!opened) arrange();
    gestureBase = progress.peek();
    return;
  }
  if (gestureBase === null) return;
  if (event.phase === "update") {
    // Fingers up is negative Y.
    const next = gestureBase - event.totalY / OVERVIEW_GESTURE_TRAVEL_PX;
    animation.set(PROGRESS, Math.min(1, Math.max(0, next)));
    return;
  }
  if (event.phase === "cancel") {
    settle(opened);
  } else if (Math.abs(event.velocityY) > OVERVIEW_GESTURE_VELOCITY_THRESHOLD) {
    settle(event.velocityY < 0);
  } else {
    settle(progress.peek() > 0.5);
  }
}

/** Close the overview; with `windowId`, switch to that window first. */
export function closeOverview(windowId?: string): void {
  if (windowId !== undefined && host && slots.peek().has(windowId)) {
    const target = host.windows().find((window) => window.id === windowId);
    // Activating the focused window again would minimize it.
    if (target && !target.focused) host.activate(windowId);
  }
  settle(false);
}

/** Re-arrange after windows came or went; a workspace switch closes. */
export function syncOverview(): void {
  if (!opened || !host) return;
  if (host.workspaces() !== workspaces) {
    settle(false);
    return;
  }
  const current = host.windows().map((window) => window.id).sort().join("\n");
  if (current === [...slots.peek().keys()].sort().join("\n")) return;
  arrange();
  settle(true);
}

/** Managed-window transform that moves `rect` into the window's overview slot. */
export function overviewTransform(windowId: string, rect: () => OverviewRect) {
  return computed(() => {
    const slot = slots().get(windowId);
    const p = progress();
    if (!slot || p === 0) return IDENTITY;
    const from = rect();
    const scale = slot.width / Math.max(1, from.width);
    return {
      scale: 1 + (scale - 1) * p,
      translateX: (slot.x + slot.width / 2 - from.x - from.width / 2) * p,
      translateY: (slot.y + slot.height / 2 - from.y - from.height / 2) * p,
    };
  });
}

/** How visible the overview makes a window whose workspace is hidden: 0…1. */
export function overviewOpacity(windowId: string) {
  return computed(() => (slots().has(windowId) ? progress() : 0));
}

export function toggleOverview(): void {
  if (!opened) arrange();
  settle(!opened);
}

export function registerOverview(server: IpcServer, overviewHost: OverviewHost): void {
  ipc = server;
  host = overviewHost;
  server.handle("overview.get", state);
  server.handle("overview.close", (params) => {
    const windowId = (params as { windowId?: string } | undefined)?.windowId;
    closeOverview(typeof windowId === "string" ? windowId : undefined);
    return state();
  });
  server.handle("overview.toggle", () => {
    toggleOverview();
    return state();
  });
}
