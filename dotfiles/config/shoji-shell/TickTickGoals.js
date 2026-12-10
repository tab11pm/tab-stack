.pragma library

const MONTHS = ["янв.", "февр.", "март", "апр.", "май", "июнь", "июль", "авг.", "сент.", "окт.", "нояб.", "дек."];

// TickTick sends "+0000"; ECMAScript only guarantees "+00:00".
function time(value) {
    return typeof value === "string" ? Date.parse(value.replace(/([+-]\d\d)(\d\d)$/, "$1:$2")) : NaN;
}

function day(ms, shift) {
    const date = new Date(ms);
    return new Date(date.getFullYear(), date.getMonth(), date.getDate() + (shift || 0)).getTime();
}

// Goals from two days ago to a month ahead, plus undated ones, in one lane per project like TickTick's timeline.
function timeline(tasks, projects, now) {
    const today = day(now);
    const from = day(today, -2);
    const to = day(today, 32);
    const days = [];
    for (let start = from; start < to; start = day(start, 1)) {
        const date = new Date(start);
        days.push({ start: start, number: date.getDate(), today: start === today,
            weekend: date.getDay() === 0 || date.getDay() === 6,
            month: start === from || date.getDate() === 1 ? MONTHS[date.getMonth()] : "" });
    }
    const lanes = projects.slice().sort((a, b) => (a.sortOrder || 0) - (b.sortOrder || 0))
        .map(project => ({ id: project.id, name: project.name, color: project.color || "", goals: [] }));
    const byId = {};
    for (const lane of lanes) byId[lane.id] = lane;
    for (const task of tasks) {
        const due = time(task.dueDate);
        const start = isFinite(due) ? day(time(task.startDate) < due ? time(task.startDate) : due) : NaN;
        const end = isFinite(due) ? Math.max(day(due, 1), due) : NaN;
        if (end <= from || start >= to) continue;
        let lane = byId[task.projectId];
        if (!lane) lanes.push(lane = byId[task.projectId] = { id: task.projectId, name: "Входящие", color: "", goals: [] });
        lane.goals.push({ id: task.id, projectId: task.projectId, title: task.title, color: lane.color, start: start, end: end });
    }
    // Undated goals go last.
    for (const lane of lanes)
        lane.goals.sort((a, b) => (isFinite(a.start) ? a.start : Infinity) - (isFinite(b.start) ? b.start : Infinity));
    return { from: from, to: to, days: days, lanes: lanes.filter(lane => lane.goals.length) };
}

function dueTasks(tasks, projects, now, overdue) {
    const start = day(now);
    const end = day(now, 1);
    const byId = Object.create(null);
    for (const project of projects) byId[project.id] = project;
    return tasks.filter(task => {
        const due = time(task.dueDate);
        return byId[task.projectId] && (overdue ? due < (task.isAllDay ? start : now) : due >= start && due < end);
    })
        .map(task => {
            const date = new Date(time(task.dueDate));
            const dateLabel = date.getDate() + " " + MONTHS[date.getMonth()]
                + (date.getFullYear() === new Date(now).getFullYear() ? "" : " " + date.getFullYear());
            const timeLabel = date.getHours() + ":" + String(date.getMinutes()).padStart(2, "0");
            return { id: task.id, projectId: task.projectId, title: task.title, due: date.getTime(),
                color: byId[task.projectId].color || "", project: byId[task.projectId].name,
                when: [overdue ? dateLabel : "", task.isAllDay ? "" : timeLabel].filter(Boolean).join(" · ") };
        })
        .sort((a, b) => a.due - b.due);
}
