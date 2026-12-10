.pragma library

// Search in Settings: every row label and section title of the pages
// (read from the page files with grep), matched in the shown language and
// in English.

const PAGES = { AccountPage: "account", AppearancePage: "appearance", LayoutPage: "layout", DisplaysPage: "displays", DisksPage: "disks", DockPage: "dock", WidgetsPage: "widgets", MascotPage: "mascot", NotificationsPage: "notifications", ClockPage: "clock", SystemPage: "system", KeysPage: "keys", AboutPage: "about" };

function parseIndex(out) {
    const r = [];
    const seen = {};
    for (const line of String(out || "").split("\n")) {
        const m = /^([A-Za-z]+)\.qml:\s*(label|title):\s*I18n\.t\("((?:[^"\\]|\\.)*)"/.exec(line);
        if (!m || !PAGES[m[1]])
            continue;
        const key = m[1] + "|" + m[3];
        if (seen[key])
            continue;
        seen[key] = true;
        r.push({ page: PAGES[m[1]], text: m[3].replace(/\\"/g, '"'), section: m[2] === "title" });
    }
    return r;
}

// Lowercase without accents, Turkish-aware: İ I ı i all become "i".
function fold(s) {
    return String(s || "").replace(/[İIı]/g, "i").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
}

function search(index, query, translate) {
    const words = fold(query).split(/\s+/).filter(w => w !== "");
    if (words.length === 0)
        return [];
    const q = words.join(" ");
    const hits = [];
    for (const e of index || []) {
        const shown = translate ? translate(e.text) : e.text;
        const hay = fold(shown) + " | " + fold(e.text);
        if (!words.every(w => hay.indexOf(w) >= 0))
            continue;
        const starts = fold(shown).indexOf(q) === 0 || fold(e.text).indexOf(q) === 0;
        hits.push({ page: e.page, text: e.text, shown: shown, section: e.section, rank: (starts ? 0 : 2) + (e.section ? 0 : 1) });
    }
    hits.sort((a, b) => a.rank - b.rank);
    return hits.slice(0, 12);
}
