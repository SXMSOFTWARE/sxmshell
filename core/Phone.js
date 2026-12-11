.pragma library

// Phone link (KDE Connect): scripts/phone.sh lists devices as
//   dev <id> <name> <paired 0|1> <reachable 0|1> <charge -1..100> <charging 0|1>
// (tab separated), or the single line "nodaemon" when kdeconnectd isn't there.

function parse(text) {
    const r = { available: true, devices: [] };
    for (const line of String(text || "").split("\n")) {
        if (line.trim() === "nodaemon")
            r.available = false;
        const f = line.split("\t");
        if (f[0] !== "dev" || !/^[A-Za-z0-9_-]+$/.test(f[1] || ""))
            continue;
        const charge = Number(f[5]);
        r.devices.push({
            id: f[1],
            name: (f[2] || f[1]).trim(),
            paired: f[3] === "1",
            reachable: f[4] === "1",
            charge: isFinite(charge) && charge >= 0 && charge <= 100 ? charge : -1,
            charging: f[6] === "1"
        });
    }
    // Reachable and paired first.
    r.devices.sort((a, b) => (b.reachable && b.paired) - (a.reachable && a.paired) || a.name.localeCompare(b.name));
    return r;
}

// The device the shell shows: the chosen one if it is there, else the
// first paired and reachable one.
function pick(devices, chosen) {
    const list = devices || [];
    return list.find(d => d.id === chosen) || list.find(d => d.paired && d.reachable) || list.find(d => d.paired) || null;
}

function batteryIcon(charge, charging) {
    if (charge < 0)
        return "smartphone";
    if (charging)
        return "battery_charging_full";
    if (charge >= 90)
        return "battery_full";
    if (charge >= 20)
        return "battery_" + Math.max(1, Math.min(6, Math.floor(charge / 15))) + "_bar";
    return "battery_alert";
}
