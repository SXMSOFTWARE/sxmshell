.pragma library

// VPN programs found on the computer, and NetworkManager's VPN and
// WireGuard connections: what is installed, what is connected, and the
// commands that connect and disconnect each.
//
// A program: its id, name, the binary, the status command, connect and
// disconnect, how to read "connected" from the status, and how its desktop
// app is named (to open it).

const PROVIDERS = [
    { id: "mullvad", name: "Mullvad VPN", bin: "mullvad", status: "mullvad status", up: ["mullvad", "connect"], down: ["mullvad", "disconnect"],
        on: t => /^\s*Connected\b/mi.test(t), app: /mullvad/i },
    { id: "protonvpn", name: "Proton VPN", bin: "protonvpn-cli", status: "protonvpn-cli status", up: ["protonvpn-cli", "connect", "--fastest"], down: ["protonvpn-cli", "disconnect"],
        on: t => /Status:\s*Connected/i.test(t), app: /proton\s*vpn|protonvpn|proton\.vpn/i },
    { id: "nordvpn", name: "NordVPN", bin: "nordvpn", status: "nordvpn status", up: ["nordvpn", "connect"], down: ["nordvpn", "disconnect"],
        on: t => /Status:\s*Connected/i.test(t), app: /nordvpn/i },
    { id: "tailscale", name: "Tailscale", bin: "tailscale", status: "tailscale status --peers=false", up: ["pkexec", "tailscale", "up"], down: ["pkexec", "tailscale", "down"],
        on: (t, code) => code === 0 && !/stopped|logged out|NeedsLogin|not running/i.test(t), app: /tailscale/i },
    { id: "warp", name: "Cloudflare WARP", bin: "warp-cli", status: "warp-cli status", up: ["warp-cli", "connect"], down: ["warp-cli", "disconnect"],
        on: t => /Status update:\s*Connected/i.test(t), app: /cloudflare|warp/i },
    { id: "expressvpn", name: "ExpressVPN", bin: "expressvpn", status: "expressvpn status", up: ["expressvpn", "connect"], down: ["expressvpn", "disconnect"],
        on: t => /^\s*Connected to\b/mi.test(t), app: /expressvpn/i },
    { id: "windscribe", name: "Windscribe", bin: "windscribe-cli", status: "windscribe-cli status", up: ["windscribe-cli", "connect"], down: ["windscribe-cli", "disconnect"],
        on: t => /Connect state:\s*Connected/i.test(t), app: /windscribe/i },
    { id: "pia", name: "Private Internet Access", bin: "piactl", status: "piactl get connectionstate", up: ["piactl", "connect"], down: ["piactl", "disconnect"],
        on: t => /^\s*Connected\s*$/mi.test(t), app: /private internet access|\bpia\b/i },
    { id: "ivpn", name: "IVPN", bin: "ivpn", status: "ivpn status", up: ["ivpn", "connect", "-last"], down: ["ivpn", "disconnect"],
        on: t => /VPN\s*:\s*CONNECTED/.test(t), app: /^ivpn/i },
    // Desktop app only: opened, not driven.
    { id: "surfshark", name: "Surfshark", bin: "", app: /surfshark/i },
    { id: "riseup", name: "Riseup VPN", bin: "", app: /riseup/i }
];

function provider(id) {
    return PROVIDERS.find(p => p.id === id) || null;
}

// One shell command that prints, for each installed program, "#p id", its
// status output and "#c code"; then "#nm" and NetworkManager's connections.
function probe() {
    const parts = [];
    for (const p of PROVIDERS) {
        if (!p.bin)
            continue;
        parts.push("if command -v " + p.bin + " >/dev/null 2>&1; then echo '#p " + p.id + "'; timeout 4 " + p.status + " 2>&1; echo \"#c $?\"; fi");
    }
    parts.push("if command -v nmcli >/dev/null 2>&1; then echo '#nm'; nmcli -t -f NAME,TYPE,ACTIVE connection show 2>/dev/null; fi");
    return parts.join("; ");
}

function firstLine(text) {
    return String(text || "").split("\n").map(l => l.trim()).find(l => l !== "") || "";
}

// nmcli -t fields: ":" separates, "\:" is a colon inside a field.
function splitTerse(line) {
    const out = [];
    let cur = "";
    for (let i = 0; i < line.length; i++) {
        const c = line[i];
        if (c === "\\" && i + 1 < line.length) {
            cur += line[i + 1];
            i++;
        } else if (c === ":") {
            out.push(cur);
            cur = "";
        } else {
            cur += c;
        }
    }
    out.push(cur);
    return out;
}

function parse(out) {
    const providers = [], connections = [];
    let cur = null, buf = [], inNm = false;
    const finish = code => {
        const p = provider(cur);
        if (p) {
            const text = buf.join("\n");
            providers.push({ id: p.id, name: p.name, connected: code === 0 || p.id === "tailscale" ? !!p.on(text, code) : false, detail: firstLine(text), canConnect: !!p.up });
        }
        cur = null;
        buf = [];
    };
    for (const line of String(out || "").split("\n")) {
        if (line.startsWith("#p ")) {
            inNm = false;
            cur = line.slice(3).trim();
            buf = [];
        } else if (line.startsWith("#c ") && cur) {
            finish(Number(line.slice(3)));
        } else if (line === "#nm") {
            inNm = true;
        } else if (inNm) {
            // NAME:TYPE:ACTIVE, with ":" in the name escaped as "\:".
            const f = splitTerse(line);
            if (f.length >= 3) {
                const type = f[f.length - 2];
                if (type === "vpn" || type === "wireguard")
                    connections.push({ name: f.slice(0, f.length - 2).join(":"), type: type, active: f[f.length - 1] === "yes" });
            }
        } else if (cur) {
            buf.push(line);
        }
    }
    return { providers: providers, connections: connections };
}

function command(id, connect, name) {
    if (id === "nm")
        return ["nmcli", "connection", connect ? "up" : "down", "id", name];
    const p = provider(id);
    if (!p || !p.up)
        return null;
    return (connect ? p.up : p.down).slice();
}

// Desktop apps of known VPN programs: { providerId: app }.
function matchApps(apps) {
    const m = {};
    for (const p of PROVIDERS) {
        const a = (apps || []).find(x => p.app.test(x.name || "") || p.app.test(x.id || ""));
        if (a)
            m[p.id] = a;
    }
    return m;
}

// Other apps with "VPN" in their name.
function otherApps(apps, matched) {
    const taken = Object.keys(matched || {}).map(k => matched[k].id);
    return (apps || []).filter(a => /\bvpn\b/i.test(a.name || "") && taken.indexOf(a.id) < 0);
}
