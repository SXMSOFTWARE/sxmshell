.pragma library

// Which of the fonts the shell draws with are missing from the system.
// `available` is what Qt sees (Qt.fontFamilies()); names match without
// regard to case. Returns the missing names in the order asked.
function missing(available, wanted) {
    const have = {};
    for (const f of available || [])
        have[String(f).toLowerCase()] = true;
    const out = [];
    for (const w of wanted || []) {
        const name = String(w || "").trim();
        if (name !== "" && !have[name.toLowerCase()] && out.indexOf(name) < 0)
            out.push(name);
    }
    return out;
}

// The Arch package that brings a font, so the warning can say what to install.
function packageFor(name) {
    const n = String(name || "").toLowerCase();
    if (n.indexOf("material symbols") === 0)
        return "ttf-material-symbols-variable-git";
    if (n === "inter" || n === "inter variable")
        return "inter-font";
    return "";
}
