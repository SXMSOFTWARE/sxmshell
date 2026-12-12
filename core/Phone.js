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
// The chosen device while it is connected; otherwise a connected one, so an
// old entry of the same phone (KDE Connect gives a reinstalled app a new id)
// does not hide the phone that is really there.
function pick(devices, chosen) {
    const list = devices || [];
    const mine = list.find(d => d.id === chosen);
    if (mine && mine.paired && mine.reachable)
        return mine;
    return list.find(d => d.paired && d.reachable) || mine || list.find(d => d.paired) || null;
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

// scripts/phone.sh check: "check <key> <value>" lines, read into what the
// phone page needs to say why no phone shows up.
function parseCheck(text) {
    const h = { known: false, cli: false, daemon: false, udp: "", firewall: "none", address: "", iface: "" };
    for (const line of String(text || "").split("\n")) {
        const f = line.split("\t");
        if (f[0] !== "check" || f.length < 3)
            continue;
        h.known = true;
        const v = f[2].trim();
        if (f[1] === "cli" || f[1] === "daemon")
            h[f[1]] = v === "1";
        else if (f[1] === "udp" || f[1] === "firewall" || f[1] === "address" || f[1] === "iface")
            h[f[1]] = v;
    }
    if (!/^[0-9.]*$/.test(h.address))
        h.address = "";
    if (["none", "ufw", "firewalld", "nftables", "iptables"].indexOf(h.firewall) < 0)
        h.firewall = "none";
    return h;
}

// A VPN that carries the default route also carries KDE Connect's
// broadcasts, away from the Wi-Fi the phone is on.
function isVpn(iface) {
    return /^(tun|tap|wg|ppp|tailscale|proton|mullvad|nordlynx|zt|cscotun|vpn)/i.test(String(iface || ""));
}

// Why no phone shows up, first cause first:
//   "" (a phone is reachable, or nothing is known yet), "missing", "nodaemon",
//   "port" (UDP 1716 held by another program or not open), "vpn", "firewall",
//   "network" (all looks right here: the phone side or the Wi-Fi).
function problem(h, devices) {
    if (!h || !h.known)
        return "";
    if (!h.cli)
        return "missing";
    if (!h.daemon)
        return "nodaemon";
    if (h.udp !== "" && h.udp !== "kdeconnectd")
        return "port";
    if ((devices || []).some(d => d.reachable))
        return "";
    if (isVpn(h.iface))
        return "vpn";
    if (h.firewall !== "none")
        return "firewall";
    return "network";
}

// The program holding UDP 1716, when it is someone else ("" if unknown).
function portOwner(h) {
    return h && h.udp !== "none" && h.udp !== "?" && h.udp !== "kdeconnectd" ? h.udp : "";
}

// What opens KDE Connect's ports (1714-1764, TCP and UDP) in that firewall.
// The shell never runs it: the user does, in a terminal, with sudo.
function firewallCommand(name) {
    switch (name) {
    case "ufw":
        return "sudo ufw allow 1714:1764/udp && sudo ufw allow 1714:1764/tcp";
    case "firewalld":
        return "sudo firewall-cmd --permanent --add-service=kdeconnect && sudo firewall-cmd --reload";
    case "nftables":
        return "sudo nft insert rule inet filter input udp dport 1714-1764 accept && sudo nft insert rule inet filter input tcp dport 1714-1764 accept";
    case "iptables":
        return "sudo iptables -I INPUT -p udp --dport 1714:1764 -j ACCEPT && sudo iptables -I INPUT -p tcp --dport 1714:1764 -j ACCEPT && sudo iptables-save -f /etc/iptables/iptables.rules";
    }
    return "";
}
