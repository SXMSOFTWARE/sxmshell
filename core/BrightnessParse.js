.pragma library

// Per-monitor brightness: what scripts/brightness.sh reports, and the
// command that sets one. External monitors over DDC/CI (ddcutil, by I2C
// bus), an internal panel through its backlight (brightnessctl).
//
// The script's output has sections: "#detect" (ddcutil detect --terse),
// "#vcp <bus>" (ddcutil getvcp 10 --terse for that bus) and "#backlight"
// (brightnessctl -m -c backlight).
//
// A monitor: { kind: "ddc" | "backlight", output, id, value } where output
// is the Hyprland output name ("" for a backlight: it belongs to the
// internal panel), id the bus or device, value 0..1 or -1 when unknown.

function sections(text) {
    const out = [];
    let cur = null;
    for (const line of String(text || "").split("\n")) {
        const m = /^#(\w+)\s*(.*)$/.exec(line);
        if (m) {
            cur = { name: m[1], arg: m[2].trim(), lines: [] };
            out.push(cur);
        } else if (cur) {
            cur.lines.push(line);
        }
    }
    return out;
}

function parse(text) {
    const secs = sections(text);
    const values = {};
    for (const s of secs) {
        if (s.name !== "vcp")
            continue;
        for (const l of s.lines) {
            const m = /^VCP\s+10\s+C\s+(\d+)\s+(\d+)/.exec(l.trim());
            if (m && Number(m[2]) > 0)
                values[s.arg] = Number(m[1]) / Number(m[2]);
        }
    }
    const list = [];
    for (const s of secs) {
        if (s.name === "detect") {
            let disp = null;
            const flush = () => {
                if (disp && disp.valid && disp.bus && disp.output)
                    list.push({ kind: "ddc", output: disp.output, id: disp.bus, value: values[disp.bus] ?? -1 });
            };
            for (const l of s.lines) {
                if (/^\S/.test(l)) {
                    flush();
                    disp = { valid: /^Display\s+\d+/.test(l), bus: "", output: "" };
                    continue;
                }
                if (!disp)
                    continue;
                let m = /I2C bus:\s*\/dev\/i2c-(\d+)/.exec(l);
                if (m)
                    disp.bus = m[1];
                m = /DRM connector:\s*card\d+-(\S+)/.exec(l);
                if (m)
                    disp.output = m[1];
            }
            flush();
        } else if (s.name === "backlight") {
            for (const l of s.lines) {
                const f = l.trim().split(",");
                if (f.length >= 5 && Number(f[4]) > 0)
                    list.push({ kind: "backlight", output: "", id: f[0], value: Number(f[2]) / Number(f[4]) });
            }
        }
    }
    return list;
}

// Outputs a laptop's backlight belongs to.
function internal(output) {
    return /^(eDP|LVDS|DSI)-/.test(String(output || ""));
}

function command(mon, value) {
    const pct = Math.round(Math.max(0.01, Math.min(1, Number(value) || 0)) * 100);
    if (mon.kind === "ddc")
        return ["ddcutil", "--bus", String(mon.id), "--noverify", "setvcp", "10", String(pct)];
    return ["brightnessctl", "-q", "-d", String(mon.id), "set", pct + "%"];
}

// Why no external monitor could be reached: "noddcutil", "noi2c" (the
// i2c-dev module isn't loaded), "noperm", or "".
function ddcNote(text) {
    for (const s of sections(text))
        if (s.name === "ddcnote" && /^(noddcutil|noi2c|noperm)$/.test(s.arg))
            return s.arg;
    return "";
}
