.pragma library

// Translations: English strings are the keys, i18n/<lang>.json maps them.
// Missing entries fall back to the English text.

function pickLanguage(setting, envLang, available) {
    if (setting !== "auto")
        return available.indexOf(setting) >= 0 ? setting : "en";
    const code = String(envLang || "").slice(0, 2).toLowerCase();
    return available.indexOf(code) >= 0 ? code : "en";
}

function translate(table, s, args) {
    let out = table && typeof table[s] === "string" && table[s] !== "" ? table[s] : s;
    if (args)
        for (let i = args.length; i >= 1; i--)
            out = out.split("%" + i).join(String(args[i - 1]));
    return out;
}

function placeholders(s) {
    return (s.match(/%\d/g) || []).sort().join(",");
}

function problems(table) {
    const out = [];
    for (const k in table) {
        if (typeof table[k] !== "string" || table[k] === "")
            out.push("empty: " + k);
        else if (placeholders(k) !== placeholders(table[k]))
            out.push("placeholders: " + k);
    }
    return out;
}
