import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import qs.services

// Settings -> Disks: the other SATA/HDD drives are listed with lsblk;
// Mount runs udisksctl, "At login" remembers the disk and the next start
// mounts it.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1300
    property int finishAt: 1900

    readonly property string lsblk: JSON.stringify({ blockdevices: [
        { name: "nvme0n1", path: "/dev/nvme0n1", type: "disk", size: 512110190592, model: "Samsung SSD 980", rm: false, children: [
            { name: "nvme0n1p1", path: "/dev/nvme0n1p1", type: "part", size: 1073741824, fstype: "vfat", uuid: "AAAA-1111", mountpoints: ["/boot"] },
            { name: "nvme0n1p2", path: "/dev/nvme0n1p2", type: "part", size: 510000000000, fstype: "ext4", uuid: "u-root", mountpoints: ["/"] }
        ] },
        { name: "sda", path: "/dev/sda", type: "disk", size: 1000204886016, model: "ST1000DM010", rm: false, children: [
            { name: "sda1", path: "/dev/sda1", type: "part", size: 1000203837440, fstype: "ntfs", label: "Oyunlar", uuid: "u-games", mountpoints: [null] }
        ] },
        { name: "sdb", path: "/dev/sdb", type: "disk", size: 2000398934016, model: "WDC WD20EZAZ", rm: false, children: [
            { name: "sdb1", path: "/dev/sdb1", type: "part", size: 2000397885440, fstype: "ext4", label: "Arşiv", uuid: "u-archive", mountpoints: ["/run/media/deniz/Arşiv"] }
        ] }
    ] })

    property Timer look: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (Disks.others.length !== 2)
                return console.warn("other disks:", Disks.others.length);
            const auto = StubDesktop.started.filter(c => c.indexOf("udisksctl mount") >= 0);
            if (auto.length !== 1 || auto[0].indexOf("/dev/sda1") < 0)
                console.warn("login mount:", JSON.stringify(auto));
            Disks.mount("/dev/sda1");
            Disks.mount("/dev/sda1; rm -rf ~");
            const m = StubDesktop.started.filter(c => c.indexOf("udisksctl") >= 0 && c.indexOf(" mount /dev/sda1") >= 0);
            if (m.length !== 1)
                console.warn("mount:", JSON.stringify(StubDesktop.started.filter(c => c.indexOf("udisksctl") >= 0)));
        }
    }
    property Timer login: Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.checked = true;
            Disks.setAtLogin("u-archive", true);
            Disks.setAtLogin("u-games", false);
            if (JSON.stringify(Config.disks.autoMount) !== JSON.stringify(["u-archive"]))
                console.warn("at login:", JSON.stringify(Config.disks.autoMount));
        }
    }

    function run() {
        StubProcesses.outputs = [{ match: "lsblk -J", out: root.lsblk }, { match: "udisksctl", out: "" }].concat(StubProcesses.outputs);
        Config.disks.autoMount = ["u-games"];
        Disks._autoDone = false;
        Disks.refresh();
        ShellState.openSettings("disks");
    }
}
