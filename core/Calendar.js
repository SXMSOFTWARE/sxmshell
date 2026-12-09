.pragma library

// Month grids for the calendar popout. Months are 0-based like Date.
// Dates are handled in UTC so a DST change never shifts a cell.

const DAY = 86400000;

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}

function iso(t) {
    const d = new Date(t);
    return d.getUTCFullYear() + "-" + pad(d.getUTCMonth() + 1) + "-" + pad(d.getUTCDate());
}

// 42 cells (six weeks) starting on `firstDay` (0 Sunday, 1 Monday).
// todayIso is "YYYY-MM-DD" or "".
function monthGrid(year, month, firstDay, todayIso) {
    const first = Date.UTC(year, month, 1);
    const lead = (new Date(first).getUTCDay() - firstDay + 7) % 7;
    const start = first - lead * DAY;
    const cells = [];
    for (let i = 0; i < 42; i++) {
        const t = start + i * DAY;
        const d = new Date(t);
        const wd = d.getUTCDay();
        const s = iso(t);
        cells.push({
            day: d.getUTCDate(),
            inMonth: d.getUTCMonth() === month,
            iso: s,
            today: s === todayIso,
            weekend: wd === 0 || wd === 6
        });
    }
    return cells;
}

// ISO 8601 week number.
function isoWeek(year, month, day) {
    const d = new Date(Date.UTC(year, month, day));
    const wd = d.getUTCDay() || 7;
    d.setUTCDate(d.getUTCDate() + 4 - wd);
    const yearStart = Date.UTC(d.getUTCFullYear(), 0, 1);
    return Math.ceil(((d.getTime() - yearStart) / DAY + 1) / 7);
}

function weekdayNames(firstDay) {
    const names = ["su", "mo", "tu", "we", "th", "fr", "sa"];
    return names.slice(firstDay).concat(names.slice(0, firstDay));
}
