// Pure layout data. No credentials, live collectors or Qt objects belong here.
var catalog = [
    { id: "limits", label: "Лимиты AI", width: 286, height: 270 },
    { id: "sessions", label: "Сессии", width: 340, height: 270 },
    { id: "neko", label: "Котик", width: 210, height: 210 },
    { id: "github", label: "GitHub", width: 340, height: 330 },
    { id: "github-repos", label: "GitHub · проекты", width: 286, height: 200 },
    { id: "ticktick", label: "TickTick · цели", width: 760, height: 300 },
    { id: "ticktick-add", label: "TickTick · задача", width: 286, height: 130 },
    { id: "ticktick-today", label: "TickTick · сегодня", width: 340, height: 260 },
    { id: "ticktick-overdue", label: "TickTick · просрочено", width: 340, height: 260 },
    { id: "phone-camera", label: "Камера телефона", width: 286, height: 190 },
    { id: "profile", label: "Профиль", width: 340, height: 300 },
    { id: "hermes", label: "Hermes", width: 480, height: 64 },
    { id: "deepseek", label: "DeepSeek API", width: 286, height: 190 },
    { id: "music", label: "Музыка", width: 286, height: 280 },
    { id: "weather", label: "Погода", width: 286, height: 160 },
    { id: "kolonka", label: "Колонка Яндекс", width: 340, height: 430 },
    { id: "activity", label: "Время за ПК", width: 420, height: 630 },
    { id: "home", label: "Home Zone", width: 852, height: 690 },
    { id: "gaming-home", label: "Home Zone · Gaming", width: 1468, height: 420 }
];

// The window of widgets has this many tab strips in its input mask.
var maxGroups = 6;
// The cat stays square and Hermes is a window of its own, so neither takes the width of its group.
var fixedWidth = ["neko", "hermes"];

function known(id) { return catalog.some(function (item) { return item.id === id; }); }
function object(value) { return !!value && typeof value === "object" && !Array.isArray(value); }
function cleanPlacement(value) {
    if (!object(value) || typeof value.output !== "string" || !value.output.trim()
            || ["left", "center", "right"].indexOf(value.horizontal) < 0
            || ["top", "center", "bottom"].indexOf(value.vertical) < 0
            || typeof value.x !== "number" || !Number.isFinite(value.x)
            || typeof value.y !== "number" || !Number.isFinite(value.y))
        throw new Error("Некорректное расположение виджета");
    var entry = { output: value.output, horizontal: value.horizontal, vertical: value.vertical, x: value.x, y: value.y };
    if (value.group !== undefined) {
        if (!validGroup(value.group)) throw new Error("Некорректная группа виджета");
        entry.group = value.group;
    }
    return entry;
}
function validGroup(value) { return typeof value === "string" && /^g[1-9][0-9]?$/.test(value); }
function groupIds(widgets) {
    var ids = [];
    Object.keys(widgets).forEach(function (id) {
        if (widgets[id].group && ids.indexOf(widgets[id].group) < 0) ids.push(widgets[id].group);
    });
    return ids;
}
function members(widgets, id) {
    var group = (widgets[id] || {}).group;
    return group ? Object.keys(widgets).filter(function (key) { return widgets[key].group === group; }) : [id];
}
// A group has one place: every member stands where its first member stands.
function alignGroups(widgets) {
    if (groupIds(widgets).length > maxGroups) throw new Error("В раскладке больше " + maxGroups + " групп.");
    var first = {};
    Object.keys(widgets).forEach(function (id) {
        var group = widgets[id].group;
        if (!group) return;
        if (first[group]) widgets[id] = Object.assign({}, first[group]);
        else first[group] = widgets[id];
    });
    return widgets;
}
function newGroup(widgets) {
    var ids = groupIds(widgets);
    for (var number = 1; ids.indexOf("g" + number) >= 0; number++);
    return "g" + number;
}
// The width a widget takes among the members of its group that are shown: the widest one's.
function groupWidth(shown, id) {
    var width = function (key) { return (catalog.find(function (item) { return item.id === key; }) || {}).width || 0; };
    return fixedWidth.indexOf(id) >= 0 ? width(id) : Math.max.apply(null, shown.map(width));
}
function fromLayout(layout) {
    if (!object(layout) || !object(layout.widgets)) throw new Error("Некорректная раскладка");
    var widgets = {};
    Object.keys(layout.widgets).forEach(function (id) {
        if (!known(id)) throw new Error("Неизвестный виджет: " + id);
        widgets[id] = cleanPlacement(layout.widgets[id]);
    });
    return { version: 1, layout: { id: "custom", name: "Своя раскладка", widgets: alignGroups(widgets) } };
}
function validate(value) {
    if (!object(value) || value.version !== 1 || !object(value.layout) || value.layout.id !== "custom")
        throw new Error("Некорректный файл раскладки или неизвестная версия");
    return fromLayout(value.layout);
}
function add(document, id, placement) {
    if (!known(id)) throw new Error("Неизвестный виджет");
    var next = validate(document);
    if (Object.prototype.hasOwnProperty.call(next.layout.widgets, id)) throw new Error("Виджет уже добавлен");
    next.layout.widgets[id] = cleanPlacement(placement);
    return next;
}
function remove(document, id) {
    var next = validate(document);
    delete next.layout.widgets[id];
    return next;
}
function place(document, id, placement) {
    var next = validate(document);
    if (!known(id) || !Object.prototype.hasOwnProperty.call(next.layout.widgets, id)) throw new Error("Виджет не добавлен");
    // Moving one member moves its group; only setGroup changes who is in it.
    var entry = cleanPlacement(placement);
    delete entry.group;
    if (next.layout.widgets[id].group) entry.group = next.layout.widgets[id].group;
    members(next.layout.widgets, id).forEach(function (key) { next.layout.widgets[key] = Object.assign({}, entry); });
    return next;
}
function setGroup(document, id, group) {
    var next = validate(document);
    var widgets = next.layout.widgets;
    if (!Object.prototype.hasOwnProperty.call(widgets, id)) throw new Error("Виджет не добавлен");
    var entry = Object.assign({}, widgets[id]);
    // Joining puts the widget last, so the tabs follow the order of joining.
    delete widgets[id];
    delete entry.group;
    if (group) {
        if (!validGroup(group)) throw new Error("Некорректная группа виджета");
        var host = Object.keys(widgets).find(function (key) { return widgets[key].group === group; });
        if (host) entry = Object.assign({}, widgets[host]);
        else if (groupIds(widgets).length >= maxGroups) throw new Error("В раскладке уже " + maxGroups + " групп.");
        else entry.group = group;
    }
    widgets[id] = entry;
    return next;
}
function primaryScreenName(screens, primary) {
    var connected = screens.some(function (screen) { return screen.name === primary; });
    return connected ? primary : (screens[0] || {}).name || null;
}
function resolveOutput(reference, screens, primary) {
    var main = primaryScreenName(screens, primary);
    if (reference === "primary") return main;
    if (reference === "secondary" || reference === "right") {
        var other = screens.find(function (screen) { return screen.name !== main; });
        return other ? other.name : null;
    }
    return reference;
}
function roleForOutput(name, screens, primary) {
    var main = primaryScreenName(screens, primary);
    if (name === main) return "primary";
    var other = screens.find(function (screen) { return screen.name !== main; });
    return other && other.name === name ? "secondary" : name;
}
function clampPosition(x, y, width, height, screen) {
    return { x: Math.round(Math.max(0, Math.min(Math.max(0, screen.width - width), x))),
        y: Math.round(Math.max(0, Math.min(Math.max(0, screen.height - height), y))) };
}
function toPosition(placement, width, height, screen) {
    return { x: placement.horizontal === "right" ? screen.width - width - placement.x
            : placement.horizontal === "center" ? (screen.width - width) / 2 + placement.x : placement.x,
        y: placement.vertical === "bottom" ? screen.height - height - placement.y
            : placement.vertical === "center" ? (screen.height - height) / 2 + placement.y : placement.y };
}
