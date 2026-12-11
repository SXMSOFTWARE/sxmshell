.pragma library

// Graphics driver check: what scripts/gpu-status.sh reports, and what it
// means for someone looking at a screen called "Unknown-1".
//
// Lines (tab separated):
//   gpu  <pci slot>  <vendor id>  <driver or "">  <name>
//   card <driver>               one per /sys/class/drm/cardN
//   lockdown <none|integrity|confidentiality>
//   secureboot <0|1>
//   nvidia <0|1>               the nvidia module is installed
//   signer <text>              who signed it
//   blocked <0|1>              the kernel refused an unsigned module this boot

const VENDORS = { "10de": "NVIDIA", "1002": "AMD", "8086": "Intel" };
const FALLBACK = ["simple-framebuffer", "simpledrm", "efifb", "vesafb", "bochs-drm"];

function parse(text) {
    const s = { gpus: [], cards: [], lockdown: "none", secureBoot: false, nvidiaInstalled: false, signer: "", blocked: false };
    for (const line of String(text || "").split("\n")) {
        const f = line.split("\t");
        switch (f[0]) {
        case "gpu": {
            const vendorId = (f[2] || "").toLowerCase().replace(/^0x/, "");
            s.gpus.push({ slot: f[1] || "", vendorId: vendorId, vendor: VENDORS[vendorId] || "", driver: f[3] || "", name: (f[4] || "").trim() });
            break;
        }
        case "card":
            if (f[1])
                s.cards.push(f[1]);
            break;
        case "lockdown":
            s.lockdown = f[1] || "none";
            break;
        case "secureboot":
            s.secureBoot = f[1] === "1";
            break;
        case "nvidia":
            s.nvidiaInstalled = f[1] === "1";
            break;
        case "signer":
            s.signer = (f[1] || "").trim();
            break;
        case "blocked":
            s.blocked = f[1] === "1";
            break;
        }
    }
    return s;
}

// The active choice of /sys/kernel/security/lockdown: "none [integrity] confidentiality".
function lockdownMode(text) {
    const m = /\[([a-z]+)\]/.exec(String(text || ""));
    return m ? m[1] : "none";
}

// Only firmware framebuffers drive the screens: no real driver loaded.
function onFallback(s) {
    if (s.cards.length === 0)
        return s.gpus.length > 0 && s.gpus.every(g => g.driver === "");
    return s.cards.every(c => FALLBACK.indexOf(c) >= 0);
}

// { state, gpu, steps } with state one of:
//   ok        a real driver runs every screen
//   nouveau   an NVIDIA card on the open driver (works, slower in games)
//   blocked   the NVIDIA driver is installed and kernel lockdown refused it
//   missing   an NVIDIA card and no NVIDIA driver installed
//   fallback  screens on the firmware framebuffer for another reason
// Texts are English keys for I18n.
function diagnose(s) {
    const nv = s.gpus.find(g => g.vendor === "NVIDIA");
    if (!onFallback(s)) {
        if (nv && nv.driver === "nouveau")
            return { state: "nouveau", gpu: nv, steps: [] };
        return { state: "ok", gpu: nv || s.gpus[0] || null, steps: [] };
    }
    if (nv && nv.driver === "") {
        if (!s.nvidiaInstalled)
            return { state: "missing", gpu: nv, steps: ["Install the driver: sudo pacman -S nvidia-open-dkms", "Restart the computer"] };
        if (s.lockdown !== "none" || s.blocked)
            return {
                state: "blocked",
                gpu: nv,
                steps: [
                    "Kernel lockdown loads only modules signed with a key the kernel trusts",
                    "Enroll the DKMS signing key (/var/lib/dkms/mok.pub) as a Machine Owner Key through shim, then restart",
                    "Do not load a driver by hand while the desktop runs: the screen can freeze. Change it, then restart"
                ]
            };
        return { state: "fallback", gpu: nv, steps: ["The NVIDIA driver is installed but did not load: see journalctl -k -b | grep -i nvidia", "Restart the computer"] };
    }
    return { state: "fallback", gpu: s.gpus[0] || null, steps: ["No graphics driver is loaded: see journalctl -k -b"] };
}

function isProblem(state) {
    return state === "blocked" || state === "missing" || state === "fallback";
}
