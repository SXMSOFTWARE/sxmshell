.pragma library

// Connecting to Wi-Fi through nmcli: which commands to run, and what an
// nmcli error means. Pure functions, unit-tested in tests/unit.test.js.

// What went wrong, from nmcli's stderr:
//   password  NetworkManager asked for a password nobody gave (nmcli runs
//             without an agent here, so it cannot ask by itself)
//   keymgmt   the profile nmcli made has no security type (an NM bug that
//             shows up with a stale scan list); retried with an explicit one
//   notfound  the network is out of range or the scan is old
//   denied    polkit refused (not a local, active session)
//   busy      a scan was asked for too soon after the last one; harmless
//   failed    NetworkManager tried and gave up (wrong password, DHCP, ...)
//   other     anything else; the raw text is shown
function errorKind(text) {
    const t = String(text || "");
    if (t.trim() === "")
        return "";
    if (/key-mgmt: property is missing/i.test(t))
        return "keymgmt";
    if (/secrets were required|no secrets|secrets? (?:were )?not provided|password.*(?:required|missing)/i.test(t))
        return "password";
    if (/no network with ssid|not found|no access point/i.test(t))
        return "notfound";
    if (/not authori[sz]ed|insufficient privileges|permission denied/i.test(t))
        return "denied";
    if (/scanning not allowed/i.test(t))
        return "busy";
    if (/activation failed|connection activation failed|timeout|ip configuration/i.test(t))
        return "failed";
    return "other";
}

// The security type for a new profile, from nmcli's SECURITY column.
// WPA3-only networks need SAE; mixed WPA2/WPA3 ones take a WPA2 key.
function keyMgmt(security) {
    const s = String(security || "");
    return /WPA3/.test(s) && !/WPA[12]/.test(s) ? "sae" : "wpa-psk";
}

// The steps for one connect. Each step is { cmd, optional }: an optional
// step may fail without stopping the rest.
//   saved, no password  bring the saved profile up
//   saved, password     put the new password in that profile, then bring it up
//   new, password       let nmcli make the profile
//   new, open network   the same, without a password
function plan(ssid, password, saved) {
    if (saved && !password)
        return [{ cmd: ["nmcli", "connection", "up", "id", ssid], optional: false }];
    if (saved)
        return [
            { cmd: ["nmcli", "connection", "modify", "id", ssid, "wifi-sec.psk", password], optional: false },
            { cmd: ["nmcli", "connection", "up", "id", ssid], optional: false }
        ];
    if (password)
        return [{ cmd: ["nmcli", "device", "wifi", "connect", ssid, "password", password], optional: false }];
    return [{ cmd: ["nmcli", "device", "wifi", "connect", ssid], optional: false }];
}

// The retry after a "keymgmt" error: drop the broken profile nmcli left
// behind (it may not exist), make a complete one and bring it up.
function retryPlan(ssid, password, security) {
    return [
        { cmd: ["nmcli", "connection", "delete", "id", ssid], optional: true },
        { cmd: ["nmcli", "connection", "add", "type", "wifi", "con-name", ssid, "ssid", ssid, "wifi-sec.key-mgmt", keyMgmt(security), "wifi-sec.psk", password], optional: false },
        { cmd: ["nmcli", "connection", "up", "id", ssid], optional: false }
    ];
}

// A command line that is safe to show or log: the password is masked.
function masked(cmd) {
    const out = [];
    for (let i = 0; i < cmd.length; i++) {
        const prev = cmd[i - 1];
        out.push(prev === "password" || prev === "wifi-sec.psk" ? "••••" : cmd[i]);
    }
    return out;
}

// Adds an action to the queue. Only one rescan waits at a time, and a
// newer connect replaces a connect that has not started yet.
function enqueue(queue, action) {
    const q = (queue || []).slice();
    if (action.kind === "rescan" && q.some(a => a.kind === "rescan"))
        return q;
    if (action.kind === "connect") {
        const i = q.findIndex(a => a.kind === "connect");
        if (i >= 0) {
            q[i] = action;
            return q;
        }
    }
    q.push(action);
    return q;
}
