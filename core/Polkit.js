.pragma library

// Words for the polkit password box.

// An identity as people read it: its display name, else the user or group
// from "unix-user:NAME" / "unix-group:NAME".
function identityLabel(id) {
    if (!id)
        return "";
    if (id.displayName)
        return String(id.displayName);
    const s = String(id.string || "");
    const i = s.indexOf(":");
    const name = i >= 0 ? s.slice(i + 1) : s;
    return s.indexOf("unix-group:") === 0 || id.isGroup ? "group " + name : name;
}

// Prefixes of well-known action ids, most specific first.
var ACTIONS = [
    ["org.freedesktop.policykit.exec", "Run a program as administrator"],
    ["org.freedesktop.packagekit.", "Install or update software"],
    ["org.freedesktop.udisks2.", "Mount or change disks"],
    ["org.freedesktop.systemd1.", "Manage system services"],
    ["org.freedesktop.NetworkManager.", "Change network settings"],
    ["org.freedesktop.timedate1.", "Change the date and time"],
    ["org.freedesktop.hostname1.", "Change the computer's name"],
    ["org.freedesktop.locale1.", "Change the system language"],
    ["org.freedesktop.login1.", "Power off or restart"],
    ["org.freedesktop.accounts.", "Change user accounts"],
    ["org.freedesktop.Flatpak.", "Install or update Flatpak apps"],
    ["org.freedesktop.fwupd.", "Update firmware"]
];

function actionLabel(actionId) {
    const a = String(actionId || "");
    if (a === "")
        return "";
    for (const [prefix, label] of ACTIONS)
        if (a === prefix || (prefix.endsWith(".") && a.indexOf(prefix) === 0))
            return label;
    return "";
}
