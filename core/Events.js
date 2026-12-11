.pragma library

// Calendar events from .ics files (iCalendar, RFC 5545): the folders khal
// and vdirsyncer keep, and ~/.local/share/sxmshell/calendars for files you
// drop in. Only what the popout needs is read: title, start, end, all-day,
// place, and simple repeats (RRULE FREQ with INTERVAL, COUNT, UNTIL and a
// weekly BYDAY list). Times with a TZID are read as local time; times in
// UTC ("Z") are converted.

const DAY = 86400000;
const MAX_EVENTS = 3000;
const MAX_REPEATS = 800;

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}

// Local "YYYY-MM-DD" for a time in ms.
function dayKey(t) {
    const d = new Date(t);
    return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
}

function unescape(v) {
    return (v || "").replace(/\\n/gi, " ").replace(/\\([,;\\])/g, "$1").trim();
}

// "20261211" | "20261211T140000" | "20261211T110000Z" -> { t, allDay }
function parseTime(value, params) {
    const m = /^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$/.exec((value || "").trim());
    if (!m)
        return null;
    const y = +m[1], mo = +m[2] - 1, d = +m[3];
    if (!m[4] || /VALUE=DATE(?!-)/i.test(params || ""))
        return { t: new Date(y, mo, d).getTime(), allDay: true };
    const h = +m[4], mi = +m[5], s = +(m[6] || 0);
    if (m[7])
        return { t: Date.UTC(y, mo, d, h, mi, s), allDay: false };
    return { t: new Date(y, mo, d, h, mi, s).getTime(), allDay: false };
}

// "PT1H30M", "P1D", "-PT15M" -> ms
function parseDuration(v) {
    const m = /^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$/.exec((v || "").trim());
    if (!m)
        return 0;
    const ms = (((+(m[2] || 0) * 7 + +(m[3] || 0)) * 24 + +(m[4] || 0)) * 60 + +(m[5] || 0)) * 60000 + +(m[6] || 0) * 1000;
    return m[1] === "-" ? -ms : ms;
}

function parseRule(v) {
    const r = {};
    for (const part of (v || "").split(";")) {
        const i = part.indexOf("=");
        if (i > 0)
            r[part.slice(0, i).toUpperCase()] = part.slice(i + 1);
    }
    if (["DAILY", "WEEKLY", "MONTHLY", "YEARLY"].indexOf(r.FREQ) < 0)
        return null;
    const until = r.UNTIL ? parseTime(r.UNTIL, "") : null;
    return {
        freq: r.FREQ,
        interval: Math.max(1, +(r.INTERVAL || 1)),
        count: r.COUNT ? Math.max(1, +r.COUNT) : 0,
        until: until ? until.t + (until.allDay ? DAY - 1 : 0) : 0,
        byDay: r.BYDAY ? r.BYDAY.split(",").map(d => ["SU", "MO", "TU", "WE", "TH", "FR", "SA"].indexOf(d.replace(/^[+-]?\d+/, ""))).filter(x => x >= 0) : []
    };
}

// Text of one or more .ics files -> [{ uid, title, start, end, allDay, place, rule, skip }]
function parseIcs(text) {
    const lines = (text || "").replace(/\r\n/g, "\n").replace(/\n[ \t]/g, "").split("\n");
    const out = [];
    let ev = null;
    let depth = 0;
    for (const line of lines) {
        if (/^BEGIN:VEVENT$/i.test(line)) {
            ev = { uid: "", title: "", start: 0, end: 0, allDay: false, place: "", rule: null, skip: [], dur: 0, recurrence: false };
            depth = 0;
            continue;
        }
        if (!ev)
            continue;
        if (/^BEGIN:/i.test(line)) {
            depth++; // VALARM and friends: their lines are not the event's
            continue;
        }
        if (/^END:/i.test(line) && depth > 0) {
            depth--;
            continue;
        }
        if (/^END:VEVENT$/i.test(line)) {
            if (ev.start && !ev.cancelled && !ev.recurrence) {
                if (!ev.end)
                    ev.end = ev.dur ? ev.start + ev.dur : ev.start + (ev.allDay ? DAY : 0);
                delete ev.dur;
                delete ev.cancelled;
                delete ev.recurrence;
                out.push(ev);
                if (out.length >= MAX_EVENTS)
                    break;
            }
            ev = null;
            continue;
        }
        if (depth > 0)
            continue;
        const colon = line.indexOf(":");
        if (colon < 1)
            continue;
        const head = line.slice(0, colon);
        const value = line.slice(colon + 1);
        const semi = head.indexOf(";");
        const name = (semi < 0 ? head : head.slice(0, semi)).toUpperCase();
        const params = semi < 0 ? "" : head.slice(semi + 1);
        if (name === "SUMMARY")
            ev.title = unescape(value);
        else if (name === "LOCATION")
            ev.place = unescape(value);
        else if (name === "UID")
            ev.uid = value.trim();
        else if (name === "DTSTART") {
            const p = parseTime(value, params);
            if (p) {
                ev.start = p.t;
                ev.allDay = p.allDay;
            }
        } else if (name === "DTEND") {
            const p = parseTime(value, params);
            if (p)
                ev.end = p.t;
        } else if (name === "DURATION")
            ev.dur = parseDuration(value);
        else if (name === "RRULE")
            ev.rule = parseRule(value);
        else if (name === "EXDATE") {
            for (const v of value.split(",")) {
                const p = parseTime(v, params);
                if (p)
                    ev.skip.push(dayKey(p.t));
            }
        } else if (name === "STATUS")
            ev.cancelled = /^CANCELLED$/i.test(value.trim());
        else if (name === "RECURRENCE-ID")
            ev.recurrence = true; // a moved single repeat: the series covers the day
    }
    return out;
}

function addMonths(t, n) {
    const d = new Date(t);
    const day = d.getDate();
    d.setDate(1);
    d.setMonth(d.getMonth() + n);
    const last = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
    if (day > last)
        return 0; // 31st in a 30-day month: no repeat that month (RFC 5545)
    d.setDate(day);
    return d.getTime();
}

// The starts of one event's repeats that overlap [from, to).
function starts(ev, from, to) {
    const len = Math.max(0, ev.end - ev.start);
    if (!ev.rule)
        return ev.start < to && ev.start + Math.max(len, 1) > from ? [ev.start] : [];
    const r = ev.rule;
    const res = [];
    let n = 0;
    const keep = t => {
        n++;
        if (r.until && t > r.until)
            return false;
        if (t < to && t + Math.max(len, 1) > from && ev.skip.indexOf(dayKey(t)) < 0)
            res.push(t);
        return !(r.count && n >= r.count) && t < to;
    };
    if (r.freq === "WEEKLY" && r.byDay.length) {
        // Each listed weekday of every `interval`-th week, from the start's week.
        const s = new Date(ev.start);
        const weekStart = new Date(s.getFullYear(), s.getMonth(), s.getDate() - s.getDay(), s.getHours(), s.getMinutes(), s.getSeconds()).getTime();
        const days = r.byDay.slice().sort((a, b) => a - b);
        for (let w = 0; w < MAX_REPEATS; w += 1) {
            const base = new Date(weekStart);
            base.setDate(base.getDate() + w * 7 * r.interval);
            let go = true;
            for (const wd of days) {
                const d = new Date(base);
                d.setDate(d.getDate() + wd);
                const t = d.getTime();
                if (t < ev.start)
                    continue;
                if (!keep(t)) {
                    go = false;
                    break;
                }
            }
            if (!go)
                break;
        }
        return res;
    }
    for (let i = 0; i < MAX_REPEATS; i++) {
        let t;
        if (r.freq === "DAILY" || r.freq === "WEEKLY") {
            const d = new Date(ev.start);
            d.setDate(d.getDate() + i * r.interval * (r.freq === "WEEKLY" ? 7 : 1));
            t = d.getTime();
        } else {
            t = addMonths(ev.start, i * r.interval * (r.freq === "YEARLY" ? 12 : 1));
            if (!t)
                continue;
        }
        if (!keep(t))
            break;
    }
    return res;
}

// Every repeat in [from, to), soonest first:
// [{ title, place, start, end, allDay, day }]
function occurrences(events, from, to) {
    const out = [];
    const seen = {};
    for (const ev of events || []) {
        for (const s of starts(ev, from, to)) {
            const key = (ev.uid || ev.title) + "@" + s;
            if (seen[key])
                continue;
            seen[key] = true;
            out.push({ title: ev.title || "(no title)", place: ev.place, start: s, end: s + (ev.end - ev.start), allDay: ev.allDay, day: dayKey(s) });
        }
    }
    out.sort((a, b) => a.start - b.start || (b.allDay ? 1 : 0) - (a.allDay ? 1 : 0) || a.title.localeCompare(b.title));
    return out;
}

// "YYYY-MM-DD" -> [occurrence] for each day an occurrence touches.
function byDay(list) {
    const map = {};
    for (const o of list || []) {
        let t = new Date(o.start);
        t = new Date(t.getFullYear(), t.getMonth(), t.getDate()).getTime();
        const last = Math.max(o.start, o.end - 1);
        for (let i = 0; t <= last && i < 62; i++) {
            const k = dayKey(t);
            (map[k] = map[k] || []).push(o);
            const d = new Date(t);
            d.setDate(d.getDate() + 1);
            t = d.getTime();
        }
    }
    return map;
}

// The event to show in the island: running now or starting within `ahead`
// ms (all-day ones are left out), or null.
function upcoming(list, now, ahead) {
    for (const o of list || []) {
        if (o.allDay || o.end <= now)
            continue;
        return o.start <= now + ahead ? o : null;
    }
    return null;
}
