import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

const context = vm.createContext({ Date });
vm.runInContext(fs.readFileSync(new URL('./TickTickGoals.js', import.meta.url), 'utf8').replace('.pragma library', ''), context);
const now = new Date(2026, 11, 1, 12, 0).getTime();
const iso = (date) => date.toISOString().replace('Z', '+0000');
const projects = [{ id: 'a', name: 'Личный', color: '#f00' }];
const tasks = [
    { id: '1', projectId: 'a', title: 'today all-day', isAllDay: true, dueDate: iso(new Date(2026, 11, 1)) },
    { id: '2', projectId: 'a', title: 'today 18:05', dueDate: iso(new Date(2026, 11, 1, 18, 5)) },
    { id: '3', projectId: 'a', title: 'overdue', isAllDay: true, dueDate: iso(new Date(2026, 10, 28)) },
    { id: '4', projectId: 'a', title: 'tomorrow', isAllDay: true, dueDate: iso(new Date(2026, 11, 2)) },
    { id: '5', projectId: 'other', title: 'excluded project', dueDate: iso(new Date(2026, 11, 1)) },
];
const list = context.dueTasks(tasks, projects, now, false);
assert.deepEqual(list.map(task => task.title), ['today all-day', 'today 18:05']);
assert.deepEqual(list.map(task => task.when), ['', '18:05']);
assert.equal(list[0].color, '#f00');
assert.equal(list[0].project, 'Личный');

const overdue = context.dueTasks([
    ...tasks,
    { projectId: 'a', title: 'earlier today', dueDate: iso(new Date(2026, 11, 1, 9, 5)) },
    { projectId: 'a', title: 'old task', isAllDay: true, dueDate: iso(new Date(2025, 11, 31)) },
    { projectId: 'a', title: 'due now', dueDate: iso(new Date(now)) },
    { projectId: 'a', title: 'undated' },
    { projectId: 'other', title: 'excluded overdue task', dueDate: iso(new Date(2026, 10, 28)) },
], projects, now, true);
assert.deepEqual(overdue.map(task => task.title), ['old task', 'overdue', 'earlier today']);
assert.deepEqual(overdue.map(task => task.when), ['31 дек. 2025', '28 нояб.', '1 дек. · 9:05']);
