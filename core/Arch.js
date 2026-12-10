.pragma library

// Parsers for the Arch-specific readouts (kernel, packages, pending
// updates). Pure functions, unit tested in tests/unit.test.js.

// `checkupdates` / `yay -Qua` / `paru -Qua` print one package per line:
//   name old-version -> new-version [ignored]
var updateLine = /^(\S+)\s+(\S+)\s+->\s+(\S+)(\s+\[ignored\])?\s*$/;

// Lines after a "#aur" marker line come from the AUR helper.
function parseUpdates(text) {
    var out = [];
    var aur = false;
    var lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var l = lines[i].trim();
        if (l === "#aur") {
            aur = true;
            continue;
        }
        var m = updateLine.exec(l);
        if (m)
            out.push({ name: m[1], from: m[2], to: m[3], ignored: !!m[4], aur: aur });
    }
    return out;
}

// "6.12.3.arch1-1" -> "6.12.4.arch1-1": { same: "6.12.", from: "3.arch1-1", to: "4.arch1-1" }.
// The unchanged part ends at a separator, so a number is never split.
function versionDiff(from, to) {
    var n = 0;
    while (n < from.length && n < to.length && from[n] === to[n])
        n++;
    if (n === from.length && n === to.length)
        return { same: from, from: "", to: "" };
    var cut = 0;
    for (var i = n - 1; i >= 0; i--) {
        if (".-:+_~".indexOf(from[i]) >= 0) {
            cut = i + 1;
            break;
        }
    }
    return { same: from.slice(0, cut), from: from.slice(cut), to: to.slice(cut) };
}

// Packages whose new version is only used after a reboot.
var rebootPackages = /^(linux(-lts|-zen|-hardened|-rt)?|systemd|glibc|intel-ucode|amd-ucode|nvidia(-dkms|-open|-open-dkms|-lts|-utils)?)$/;

function needsReboot(name) {
    return rebootPackages.test(name);
}

function decodeEntities(t) {
    return t.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&amp;/g, "&").trim();
}

function tag(xml, name) {
    var m = new RegExp("<" + name + ">([\\s\\S]*?)</" + name + ">").exec(xml);
    return m ? decodeEntities(m[1]) : "";
}

var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

// UTC ms from a date, a time and a "+hhmm" offset ("" = UTC).
function utc(y, mo, d, h, mi, sec, offset) {
    var t = Date.UTC(y, mo, d, h, mi, sec);
    var o = /^([+-])(\d\d):?(\d\d)$/.exec(offset || "");
    if (o)
        t -= (o[1] === "-" ? -1 : 1) * (Number(o[2]) * 60 + Number(o[3])) * 60000;
    return t;
}

// "Fri, 05 Dec 2026 10:00:00 +0000" -> ms. Parsed by hand: Qt's JavaScript
// engine does not read RFC 822 dates with Date.parse.
function rfc822(s) {
    var m = /(\d{1,2}) (\w{3}) (\d{4}) (\d\d):(\d\d)(?::(\d\d))? ?([+-]\d{4}|GMT|UTC|Z)?/.exec(String(s || ""));
    if (!m)
        return NaN;
    var mo = months.indexOf(m[2]);
    if (mo < 0)
        return NaN;
    return utc(Number(m[3]), mo, Number(m[1]), Number(m[4]), Number(m[5]), Number(m[6] || 0), /^[+-]/.test(m[7] || "") ? m[7] : "");
}

// https://archlinux.org/feeds/news/ -> [{ title, link, date (ms), intervention }]
function parseNews(rss) {
    var out = [];
    var re = /<item>([\s\S]*?)<\/item>/g;
    var m;
    while ((m = re.exec(String(rss || ""))) !== null) {
        var title = tag(m[1], "title");
        var date = rfc822(tag(m[1], "pubDate"));
        if (title === "" || !isFinite(date))
            continue;
        out.push({ title: title, link: tag(m[1], "link"), date: date, intervention: /intervention/i.test(title) });
    }
    return out;
}

// The time (ms) of the last "starting full system upgrade" in pacman.log.
function lastUpgrade(log) {
    var re = /^\[(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)([+-]\d\d)(\d\d)\] \[PACMAN\] starting full system upgrade/gm;
    var last = 0;
    var m;
    while ((m = re.exec(String(log || ""))) !== null) {
        var d = /^(\d{4})-(\d\d)-(\d\d)T(\d\d):(\d\d):(\d\d)$/.exec(m[1]);
        last = utc(Number(d[1]), Number(d[2]) - 1, Number(d[3]), Number(d[4]), Number(d[5]), Number(d[6]), m[2] + m[3]);
    }
    return last;
}

// News posted since the last upgrade (unknown upgrade time: none), newest first.
function unreadNews(news, since) {
    if (!(since > 0))
        return [];
    return news.filter(function (n) {
        return n.date > since;
    }).sort(function (a, b) {
        return b.date - a.date;
    });
}

// Output of SystemInfo's probe, one value per line:
//   uname -r / hostname / ID=... / PRETTY_NAME="..." / package count
function parseSysInfo(text) {
    var info = { kernel: "", host: "", distroId: "", distro: "", packages: 0 };
    var lines = String(text || "").split("\n");
    var plain = [];
    for (var i = 0; i < lines.length; i++) {
        var l = lines[i].trim();
        if (l === "")
            continue;
        var kv = /^([A-Z_]+)=(.*)$/.exec(l);
        if (kv) {
            var v = kv[2].replace(/^"(.*)"$/, "$1");
            if (kv[1] === "ID")
                info.distroId = v;
            else if (kv[1] === "PRETTY_NAME")
                info.distro = v;
        } else {
            plain.push(l);
        }
    }
    info.kernel = plain[0] || "";
    info.host = plain[1] || "";
    var n = parseInt(plain[2], 10);
    info.packages = isFinite(n) && n > 0 ? n : 0;
    return info;
}

function updatesLabel(count) {
    if (count < 0)
        return "not checked";
    if (count === 0)
        return "up to date";
    return count + (count === 1 ? " update" : " updates");
}

// The system upgrade for the terminal; with `snapshot`, a snapper or
// Timeshift snapshot first (skipped when snap-pac already takes one).
function upgradeCommand(helper, snapshot) {
    const up = helper ? helper + " -Syu" : "sudo pacman -Syu";
    if (!snapshot)
        return up;
    const snap = "if pacman -Q snap-pac >/dev/null 2>&1; then :; " +
        "elif command -v snapper >/dev/null 2>&1; then echo 'Snapshot before the update (snapper)'; sudo snapper -c root create -d 'SxMshell: before update' || ok=0; " +
        "elif command -v timeshift >/dev/null 2>&1; then echo 'Snapshot before the update (Timeshift)'; sudo timeshift --create --comments 'SxMshell: before update' --scripted || ok=0; fi; " +
        "if [ \"${ok:-1}\" = 0 ]; then read -r -p 'The snapshot failed. Continue without a snapshot? [y/N] ' a; case $a in [yYeE]*) ;; *) exit 1 ;; esac; fi; ";
    return snap + up;
}
