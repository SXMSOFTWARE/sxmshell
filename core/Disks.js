.pragma library

// Disks: lsblk -J -b -o NAME,PATH,TYPE,SIZE,FSTYPE,LABEL,UUID,MODEL,RM,MOUNTPOINTS
// -> filesystems the user can mount (Settings -> Disks).

const SYSTEM = ["/", "/boot", "/boot/efi", "/efi", "/home", "/usr", "/var", "/nix", "/gnu"];

function size(bytes) {
    const units = ["B", "KB", "MB", "GB", "TB", "PB"];
    let v = Number(bytes) || 0, i = 0;
    while (v >= 1000 && i < units.length - 1) {
        v /= 1000;
        i++;
    }
    return (v >= 10 || i === 0 ? String(Math.round(v)) : v.toFixed(1)) + " " + units[i];
}

// Under these the system keeps its own data (btrfs subvolumes, docker...).
const SYSTEM_TREES = ["/boot/", "/var/", "/usr/", "/.snapshots", "/srv", "/opt", "/root", "/nix/", "/gnu/"];

function _mounts(dev) {
    return (dev.mountpoints || [dev.mountpoint]).filter(x => x && x !== "[SWAP]");
}

// The mountpoint to show: btrfs lists every subvolume, in no fixed order,
// so take the shortest ("/" over "/var/log").
function _mount(dev) {
    const m = _mounts(dev).slice().sort((a, b) => a.length - b.length);
    return m.length ? m[0] : "";
}

function _isSystem(path) {
    return SYSTEM.indexOf(path) >= 0 || SYSTEM_TREES.some(t => path === t.replace(/\/$/, "") || path.indexOf(t.endsWith("/") ? t : t + "/") === 0);
}

function parse(json) {
    let root;
    try {
        root = JSON.parse(json);
    } catch (e) {
        return [];
    }
    const out = [];
    function visit(dev, disk) {
        const kids = dev.children || [];
        if (kids.length) {
            for (const k of kids)
                visit(k, disk);
            return;
        }
        if (!dev.fstype || dev.fstype === "swap" || /^zram/.test(dev.name || "") || dev.type === "loop" || dev.type === "rom")
            return;
        const mounted = _mount(dev);
        out.push({
            path: dev.path || "/dev/" + dev.name,
            name: dev.label || dev.name,
            fstype: dev.fstype,
            size: Number(dev.size) || 0,
            uuid: dev.uuid || "",
            disk: disk.model ? String(disk.model).trim() : disk.name,
            removable: !!(disk.rm || dev.rm),
            mounted: mounted,
            system: _mounts(dev).some(_isSystem)
        });
    }
    for (const d of (root && root.blockdevices) || [])
        visit(d, d);
    return out;
}

// Paths to mount at login: the remembered UUIDs that are present and not
// mounted yet.
function toMount(list, uuids) {
    const want = new Set(uuids || []);
    return list.filter(d => d.uuid && want.has(d.uuid) && !d.mounted).map(d => d.path);
}
