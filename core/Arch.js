.pragma library

// Parsers for the Arch-specific readouts (kernel, packages, pending
// updates). Pure functions, unit tested in tests/unit.test.js.

// `checkupdates` / `yay -Qua` / `paru -Qua` print one package per line:
//   name old-version -> new-version [ignored]
var updateLine = /^(\S+)\s+(\S+)\s+->\s+(\S+)(\s+\[ignored\])?\s*$/;

function parseUpdates(text) {
    var out = [];
    var lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var m = updateLine.exec(lines[i].trim());
        if (m)
            out.push({ name: m[1], from: m[2], to: m[3], ignored: !!m[4] });
    }
    return out;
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
