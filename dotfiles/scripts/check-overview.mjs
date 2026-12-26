// Window overview checks with a fake compositor and a fake socket; never connects to desktop IPC.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import vm from 'node:vm';

const read = path => readFileSync(new URL(path, import.meta.url), 'utf8');
const source = stripTypeScriptTypes(read('../config/shojiwm/src/overview.ts'))
    .replace(/^import [^;]*;$/gm, '').replace(/^export /gm, '');

function fixture(windows) {
    function make(value) { const s = () => s.value; s.value = value; s.peek = () => s.value; return s; }
    const progress = make(0);
    const sent = [], activated = [], handlers = new Map();
    const host = { list: windows, key: 'A:1',
        windows: () => host.list, area: () => ({ x: 0, y: 40, width: 1600, height: 800 }),
        workspaces: () => host.key, activate: id => activated.push(id) };
    const context = vm.createContext({ fakeHost: host, signal: make, computed: fn => fn,
        animationVariable: () => ({}), markManagedWindowDirty() {},
        createAnimationController: () => ({ variable: () => progress,
            set: (_, value) => { progress.value = value; }, start: (_, options) => { progress.value = options.to; } }),
        server: { handle: (name, handler) => handlers.set(name, handler), broadcast: (event, payload) => sent.push({ event, payload }) } });
    vm.runInContext(source + '\nregisterOverview(server, fakeHost);', context);
    const swipe = (phase, totalY = 0, velocityY = 0, fingers = 4) =>
        context.overviewGestureSwipe({ phase, fingers, totalY, velocityY });
    const gesture = (totalY, velocityY = 0, last = 'end') => {
        swipe('begin'); swipe('update', totalY); swipe(last, totalY, velocityY);
    };
    return { context, host, progress, sent, activated, handlers, swipe, gesture, last: () => sent.at(-1).payload };
}
const win = (id, x, y, width, height, focused = false, workspace = 1) => ({ id, monitor: 'A', workspace, title: id, focused, x, y, width, height });
const desk = () => [win('left', 0, 40, 800, 800, true), win('right', 800, 40, 800, 400), win('far', 1600, 40, 800, 800, false, 2)];

// Layout: inside the padded area, no overlaps, never scaled up, aspect and left-to-right order kept.
const { context: pure } = fixture([]);
const area = { x: 100, y: 50, width: 1600, height: 900 };
for (const count of [1, 2, 5, 12]) {
    const list = Array.from({ length: count }, (_, i) => ({ x: i * 137 % 900, y: i * 71 % 300,
        width: 300 + i * 53 % 500, height: 200 + i * 97 % 400 }));
    const rects = pure.layoutOverview(list, area);
    assert.equal(rects.length, count);
    rects.forEach((a, i) => {
        assert.ok(a.x >= 148 - 1e-6 && a.y >= 98 - 1e-6 && a.x + a.width <= 1652 + 1e-6 && a.y + a.height <= 902 + 1e-6, `inside, ${count} windows`);
        assert.ok(a.width <= list[i].width + 1e-6, 'never scaled up');
        assert.ok(Math.abs(a.width / a.height - list[i].width / list[i].height) < 1e-6, 'aspect kept');
        rects.forEach((b, j) => assert.ok(i >= j || a.x + a.width <= b.x + 1e-6 || b.x + b.width <= a.x + 1e-6
            || a.y + a.height <= b.y + 1e-6 || b.y + b.height <= a.y + 1e-6, `no overlap, ${count} windows`));
    });
    const rowOf = i => Math.round(rects[i].y + rects[i].height / 2);
    const byPlace = rects.map((r, i) => i).sort((a, b) => rowOf(a) - rowOf(b) || rects[a].x - rects[b].x);
    byPlace.forEach((i, at) => at && rowOf(i) === rowOf(byPlace[at - 1])
        && assert.ok(list[byPlace[at - 1]].x <= list[i].x, 'left-to-right order inside a row'));
}
assert.equal(pure.layoutOverview([{ x: 0, y: 0, width: 400, height: 300 }], area)[0].width, 400, 'a small window keeps its size');
// Workspaces stay together: the second workspace comes after the first whatever the window positions.
const mixed = pure.layoutOverview([{ workspace: 2, x: 0, y: 0, width: 400, height: 300 },
    { workspace: 1, x: 900, y: 0, width: 400, height: 300 }, { workspace: 1, x: 100, y: 0, width: 400, height: 300 }], area);
assert.ok(mixed[2].x < mixed[1].x && mixed[1].x < mixed[0].x, 'workspace 1 left to right, then workspace 2');

// A long swipe up opens; the slot lands where the transform puts the window, off-screen tiles included.
let t = fixture(desk());
t.gesture(-200);
assert.equal(t.progress.value, 1);
assert.equal(t.last().open, true);
assert.equal(t.last().slots.length, 3);
for (const window of t.host.list) {
    const slot = t.last().slots.find(s => s.windowId === window.id);
    const fly = t.context.overviewTransform(window.id, () => window)();
    assert.ok(Math.abs(window.width * fly.scale - slot.width) < 1e-6);
    assert.ok(Math.abs(window.x + window.width / 2 + fly.translateX - slot.x - slot.width / 2) < 1e-6);
    assert.ok(slot.x >= 0 && slot.x + slot.width <= 1600, 'the tile beyond the edge comes into view');
    assert.equal(t.context.overviewOpacity(window.id)(), 1, 'a window of a hidden workspace is shown');
}
assert.equal(t.context.overviewOpacity('nobody')(), 0);
// Halfway through the fingers the windows are halfway there.
t = fixture(desk());
t.swipe('begin'); t.swipe('update', -150);
assert.equal(t.progress.value, 0.5);
assert.equal(t.context.overviewOpacity('far')(), 0.5, 'hidden workspaces fade in with the fingers');
assert.equal(t.context.overviewTransform('nobody', () => t.host.list[0])().scale, 1, 'a window without a slot stays put');
t.swipe('end', -150);
assert.equal(t.last().open, false, 'released at the middle: back');
assert.equal(t.progress.value, 0);

t = fixture(desk());
t.gesture(-30, -1500);
assert.equal(t.last().open, true, 'a short fast flick opens');
t.gesture(200);
assert.equal(t.last().open, false, 'four fingers down close');
assert.equal(t.progress.value, 0);
t.gesture(-200);
t.gesture(250, 0, 'cancel');
assert.equal(t.last().open, true, 'a cancelled gesture returns to where it was');
t.swipe('begin', 0, 0, 3);
assert.equal(t.last().open, false, 'the workspace gesture takes over');

// Clicks: the focused window must not be activated again (that would minimize it).
t = fixture(desk());
t.gesture(-200);
t.handlers.get('overview.close')({ windowId: 'left' });
assert.deepEqual(t.activated, []);
assert.equal(t.last().open, false);
t.gesture(-200);
t.handlers.get('overview.close')({ windowId: 'right' });
assert.deepEqual(t.activated, ['right']);
t.handlers.get('overview.close')({ windowId: 'gone' });
t.handlers.get('overview.close')(undefined);
assert.deepEqual(t.activated, ['right']);
assert.equal(t.handlers.get('overview.toggle')().open, true);
assert.equal(t.handlers.get('overview.get')().slots.length, 3);
assert.equal(t.handlers.get('overview.toggle')().open, false);

// An empty desktop never opens: the layer would swallow input with nothing to click.
t = fixture([]);
t.gesture(-300);
assert.equal(t.last().open, false);
assert.equal(t.handlers.get('overview.toggle')().open, false);

// Windows come and go while open; a workspace switch closes.
t = fixture(desk());
t.gesture(-200);
const before = t.sent.length;
t.context.syncOverview();
assert.equal(t.sent.length, before, 'nothing changed, nothing sent');
t.host.list = t.host.list.slice(0, 2);
t.context.syncOverview();
assert.equal(t.last().open, true);
assert.equal(t.last().slots.length, 2);
t.host.list = [];
t.context.syncOverview();
assert.equal(t.last().open, false, 'the last window closed');
t.host.list = desk();
t.gesture(-200);
t.host.key = 'A:2';
t.context.syncOverview();
assert.equal(t.last().open, false, 'a workspace switch closes');

// Shell singleton: the layer closes locally before the compositor answers.
const qml = read('../config/shoji-shell/Overview.qml');
const funcs = [...qml.matchAll(/^    function \w+\([^\n]*\) \{/gm)].map(match => {
    let depth = 1, end = match.index + match[0].length;
    while (depth && end < qml.length) { if (qml[end] === '{') depth++; if (qml[end] === '}') depth--; end++; }
    return qml.slice(match.index, end);
});
const wire = [];
const shell = vm.createContext({ open: false, slots: [], sequence: 0,
    socket: { connected: true, write: line => wire.push(JSON.parse(line)), flush() {} } });
vm.runInContext(funcs.join('\n'), shell);
shell.apply({ open: true, slots: [{ windowId: 'a' }] });
assert.equal(shell.open, true);
shell.close('a');
assert.equal(shell.open, false);
assert.deepEqual(wire.at(-1).params, { windowId: 'a' });
shell.apply({ open: true, slots: [] });
assert.equal(shell.open, false, 'no slots, no layer');
shell.apply({ open: true, slots: [{ windowId: 'a' }] });
shell.socket.connected = false;
shell.close('');
assert.equal(shell.open, false, 'closes without a compositor');
console.log('Overview: layout, gesture, clicks, empty desktop, sync and shell close passed');
