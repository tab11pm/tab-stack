pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import "WidgetLayoutState.js" as LayoutState
import "WidgetLibraryState.js" as LibraryState

Singleton {
    id: root
    property string primaryOutputName: Monitors.primary
    readonly property var primaryOutput: Quickshell.screens.find(s => s.name === primaryOutputName)
        || Quickshell.screens[0] || null
    readonly property var secondaryOutput: Quickshell.screens.find(screen =>
        screen.name !== (primaryOutput || {}).name) || null
    // Each entry owns its output and edge offsets. Add future arrangements here.
    readonly property var configuredLayouts: [
        { id: "empty", name: "Без виджетов", widgets: {} },
        { id: "home-zone", name: "Home Zone", widgets: {
            home: { output: "primary", horizontal: "center", vertical: "center", x: 0, y: 0 }
        } },
        { id: "gaming-home-zone", name: "Home Zone · Gaming", widgets: {
            "gaming-home": { output: "secondary", horizontal: "center", vertical: "center", x: 0, y: 0 }
        } },
        { id: "default", name: "Текущая раскладка", widgets: {
            limits: { output: "primary", horizontal: "left", vertical: "top", x: 16, y: 68 },
            sessions: { output: "primary", horizontal: "left", vertical: "center", x: 16, y: 0 },
            neko: { output: "primary", horizontal: "right", vertical: "bottom", x: 314, y: 16 },
            github: { output: "primary", horizontal: "right", vertical: "top", x: 16, y: 68 },
            profile: { output: "primary", horizontal: "right", vertical: "center", x: 16, y: 0 },
            hermes: { output: "primary", horizontal: "center", vertical: "top", x: 0, y: 68 },
            deepseek: { output: "primary", horizontal: "left", vertical: "bottom", x: 16, y: 16 },
            music: { output: "primary", horizontal: "right", vertical: "bottom", x: 16, y: 16 }
        } },
        { id: "activity", name: "Время за ПК", widgets: {
            activity: { output: "primary", horizontal: "center", vertical: "center", x: 0, y: 0 }
        } },
        { id: "default-activity", name: "Текущая раскладка · Время за ПК", widgets: {
            limits: { output: "primary", horizontal: "left", vertical: "top", x: 16, y: 68 },
            sessions: { output: "primary", horizontal: "left", vertical: "center", x: 16, y: 0 },
            neko: { output: "primary", horizontal: "right", vertical: "bottom", x: 314, y: 16 },
            github: { output: "primary", horizontal: "right", vertical: "top", x: 16, y: 68 },
            profile: { output: "primary", horizontal: "right", vertical: "center", x: 16, y: 0 },
            hermes: { output: "primary", horizontal: "center", vertical: "top", x: 0, y: 68 },
            deepseek: { output: "primary", horizontal: "left", vertical: "bottom", x: 16, y: 16 },
            music: { output: "primary", horizontal: "right", vertical: "bottom", x: 16, y: 16 },
            activity: { output: "primary", horizontal: "center", vertical: "top", x: 0, y: 150 }
        } },
        { id: "bottom-hud", name: "Hermes снизу", widgets: {
            hermes: { output: "primary", horizontal: "center", vertical: "bottom", x: 0, y: 84 },
            limits: { output: "primary", horizontal: "right", vertical: "bottom", x: 16, y: 16 },
            music: { output: "primary", horizontal: "right", vertical: "bottom", x: 16, y: 12, above: "limits" },
            github: { output: "primary", horizontal: "right", vertical: "top", x: 16, y: 68 },
            sessions: { output: "primary", horizontal: "left", vertical: "bottom", x: 16, y: 16 }
        } }
    ]
    readonly property var hiddenPlacement: ({ output: "", horizontal: "left", vertical: "top", x: 0, y: 0 })
    readonly property var layouts: CustomWidgetLayout.document ? CustomWidgetLayout.document.layouts : LibraryState.load(null, configuredLayouts).layouts
    readonly property var current: layout(Wallpapers.layoutId)
    property var transitions: ({})
    // The member of each group that is on screen, keyed "<layout id>/<group>". The rest of the group is unloaded.
    // shortcut: kept in memory, so a shell restart shows the first member again; persist it if that annoys.
    property var activeMembers: ({})
    // A strip of tabs and the gap under it. A group's tabs stand at the group's place and its members move over.
    readonly property int tabsReserve: 36

    function liveTransition(transition) {
        return typeof transition?.syncCovered === "function";
    }

    function setTransition(outputName, transition) {
        const next = {};
        // Destroyed screens leave dead entries behind; drop them on every change.
        for (const [name, entry] of Object.entries(transitions))
            if (name !== outputName && liveTransition(entry)) next[name] = entry;
        if (transition) next[outputName] = transition;
        transitions = next;
    }

    // A recreated screen with the same name may already have registered its own transition.
    function dropTransition(outputName, transition) {
        const entry = transitions[outputName];
        if (entry === transition || !liveTransition(entry)) setTransition(outputName, null);
    }

    function validPlacement(entry) {
        return !!entry && typeof entry === "object" && !Array.isArray(entry)
            && typeof entry.output === "string" && entry.output.trim().length > 0
            && ["left", "center", "right"].includes(entry.horizontal)
            && ["top", "center", "bottom"].includes(entry.vertical)
            && typeof entry.x === "number" && Number.isFinite(entry.x)
            && typeof entry.y === "number" && Number.isFinite(entry.y);
    }
    function validLayouts(configured) {
        const result = [];
        for (const value of Array.isArray(configured) ? configured : []) {
            if (!value || typeof value.id !== "string" || !value.id.trim()
                    || result.some(item => item.id === value.id)
                    || !value.widgets || typeof value.widgets !== "object" || Array.isArray(value.widgets)) continue;
            const widgets = {};
            for (const id of Object.keys(value.widgets)) {
                if (validPlacement(value.widgets[id]))
                    Object.defineProperty(widgets, id, { value: value.widgets[id], enumerable: true });
            }
            result.push({ id: value.id, name: typeof value.name === "string" ? value.name : value.id, mode: value.mode || "preset", widgets });
        }
        return result.length ? result : [{ id: "empty", name: "Без виджетов", widgets: {} }];
    }
    function layout(id) {
        if (id && typeof id === "object") return id;
        return layouts.find(value => value.id === id)
            || layouts.find(value => value.id === "empty") || layouts[0];
    }
    function isCustom(value) { return layout(value).mode === "custom"; }
    function placement(id, layoutId) {
        const selected = layoutId === undefined ? current : layout(layoutId);
        if (!Object.prototype.hasOwnProperty.call(selected.widgets, id)) return hiddenPlacement;
        if (groupMembers(id, selected).length < 2) return selected.widgets[id];
        const tabs = tabsPlacement(id, selected);
        return Object.assign({}, tabs, { y: tabs.y + tabsReserve });
    }
    // Members of the widget's group that may be shown, in tab order. Empty for a widget outside a group.
    function groupMembers(id, layoutId) {
        const widgets = (layoutId === undefined ? current : layout(layoutId)).widgets;
        return (widgets[id] || {}).group ? LayoutState.members(widgets, id).filter(key => Settings.enabled(key)) : [];
    }
    function groupKey(id, layoutId) {
        const selected = layoutId === undefined ? current : layout(layoutId);
        return selected.id + "/" + (selected.widgets[id] || {}).group;
    }
    function activeMember(id, layoutId) {
        const members = groupMembers(id, layoutId);
        if (!members.length) return id;
        const chosen = activeMembers[groupKey(id, layoutId)];
        return members.includes(chosen) ? chosen : members[0];
    }
    function activate(id, layoutId) {
        const next = Object.assign({}, activeMembers);
        next[groupKey(id, layoutId)] = id;
        activeMembers = next;
    }
    function groupWidth(id, layoutId) {
        const members = groupMembers(id, layoutId);
        return members.length < 2 ? 0 : LayoutState.groupWidth(members, id);
    }
    // Where the tabs of the widget's group stand. A centred group is laid out from the top of its tallest
    // member, so the tabs stay put while members of different heights come and go.
    function tabsPlacement(id, layoutId) {
        const entry = (layoutId === undefined ? current : layout(layoutId)).widgets[id];
        const screen = screenFor(entry.output);
        if (entry.vertical !== "center" || !screen) return entry;
        const tallest = Math.max(...groupMembers(id, layoutId).map(key => (LayoutState.catalog.find(item => item.id === key) || {}).height || 0));
        return Object.assign({}, entry, { vertical: "top", y: Math.max(0, (screen.height - tallest - tabsReserve) / 2 + entry.y) });
    }
    // Shown on some output right now: placed there and not asleep behind another member of its group.
    function onDesktop(id) { return !!outputFor(id) && activeMember(id) === id; }
    // Groups with something to switch between on this output: one tab strip each.
    function groupsOn(output, layoutId) {
        const selected = layoutId === undefined ? current : layout(layoutId);
        if (!output || selected.id === "empty") return [];
        return LayoutState.groupIds(selected.widgets).map(group => {
            const first = Object.keys(selected.widgets).find(id => selected.widgets[id].group === group);
            const members = groupMembers(first, selected);
            const screen = screenFor(selected.widgets[first].output);
            if (members.length < 2 || !screen || screen.name !== output.name) return null;
            return { key: selected.id + "/" + group, layout: selected, members, active: activeMember(first, selected),
                placement: tabsPlacement(first, selected) };
        }).filter(Boolean);
    }
    function screenFor(reference) {
        if (reference === "primary") return primaryOutput;
        if (reference === "secondary" || reference === "right") return secondaryOutput;
        return Quickshell.screens.find(screen => screen.name === reference) || null;
    }
    function outputFor(id, layoutId) {
        return screenFor(placement(id, layoutId).output);
    }
    function enabledOn(id, output, layoutId) {
        if (!Settings.enabled(id) || activeMember(id, layoutId) !== id) return false;
        const screen = outputFor(id, layoutId);
        return !!screen && !!output && screen.name === output.name;
    }
    function changesPlacement(id, output, before, after) {
        return enabledOn(id, output, before) && enabledOn(id, output, after)
            && JSON.stringify(placement(id, before)) !== JSON.stringify(placement(id, after));
    }
    function horizontalPosition(entry, available, size) {
        if (!validPlacement(entry)) return 0;
        return entry.horizontal === "right" ? available - size - entry.x
            : entry.horizontal === "center" ? (available - size) / 2 + entry.x : entry.x;
    }
    function verticalPosition(entry, available, size) {
        if (!validPlacement(entry)) return 0;
        return entry.vertical === "bottom" ? available - size - entry.y
            : entry.vertical === "center" ? (available - size) / 2 + entry.y : entry.y;
    }
}
