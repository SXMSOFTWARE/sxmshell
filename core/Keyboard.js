.pragma library

// Keyboard layouts from Hyprland (hyprctl devices -j, activelayout events).

const NAMES = { tr: "Turkish", us: "English (US)", gb: "English (UK)", de: "German", fr: "French", es: "Spanish", it: "Italian", ru: "Russian", ua: "Ukrainian", pl: "Polish", pt: "Portuguese", br: "Portuguese (Brazil)", nl: "Dutch", se: "Swedish", no: "Norwegian", dk: "Danish", fi: "Finnish", gr: "Greek", ar: "Arabic", ir: "Persian", az: "Azerbaijani", jp: "Japanese", kr: "Korean", cn: "Chinese", cz: "Czech", hu: "Hungarian", ro: "Romanian", bg: "Bulgarian", rs: "Serbian", hr: "Croatian", il: "Hebrew", in: "Indian", ch: "Swiss", be: "Belgian", ca: "Canadian", latam: "Spanish (Latin American)" };

function parse(text) {
    let d;
    try {
        d = JSON.parse(text);
    } catch (e) {
        return { layouts: [], active: "", keyboard: "" };
    }
    const kbs = (d && Array.isArray(d.keyboards) ? d.keyboards : []).filter(k => k && k.layout);
    const k = kbs.find(x => x.main) || kbs[0];
    if (!k)
        return { layouts: [], active: "", keyboard: "" };
    return {
        layouts: String(k.layout).split(",").map(s => s.trim()).filter(s => s !== ""),
        active: k.active_keymap || "",
        keyboard: k.name || ""
    };
}

function short(keymap, layouts) {
    const name = String(keymap || "");
    if (name === "")
        return "";
    for (const code of layouts || []) {
        const n = NAMES[code];
        if (n && (name === n || name.indexOf(n + " (") === 0 || (code === "us" && name.indexOf("English (US") === 0)))
            return code.toUpperCase();
    }
    for (const code in NAMES)
        if (name.indexOf(NAMES[code]) === 0 && (!layouts || layouts.length === 0 || layouts.indexOf(code) >= 0))
            return code.toUpperCase();
    return name.slice(0, 2).toUpperCase();
}

function fromEvent(data) {
    const s = String(data || "");
    const i = s.indexOf(",");
    return i < 0 ? { keyboard: "", active: s } : { keyboard: s.slice(0, i), active: s.slice(i + 1) };
}
