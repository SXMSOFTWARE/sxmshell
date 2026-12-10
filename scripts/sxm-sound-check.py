#!/usr/bin/env python3
"""Sound check: why the speaker is silent, and the fixes.

Finds and fixes (asking first where it matters):
  - PipeWire / WirePlumber not running for this user
  - a sound card switched off (profile "off")
  - no real output at all ("Dummy Output"): missing firmware / UCM packages
  - the output muted, nearly silent, or on a port with nothing plugged in
  - the wrong output in use: plays a sound on each one and keeps the one
    you heard

Run: sxm-sound-check.py   (--auto: only the safe fixes, no questions)
Needs pactl (libpulse) and pipewire-pulse."""

import json
import os
import shutil
import subprocess
import sys

TR = os.environ.get("LANG", "").startswith("tr")
HERE = os.path.dirname(os.path.realpath(__file__))
SOUND = os.path.join(HERE, "..", "assets", "sounds", "welcome.wav")
SERVICES = ["pipewire", "pipewire-pulse", "wireplumber"]
DRIVER_PACKAGES = ["sof-firmware", "alsa-firmware", "alsa-ucm-conf"]


def t(en, tr):
    return tr if TR else en


# ------------------------------------------------------------ decisions

def service_fixes(state):
    """state: service -> `systemctl --user is-active` answer."""
    down = [s for s in SERVICES if state.get(s) != "active"]
    return [["systemctl", "--user", "enable", "--now", *down]] if down else []


def missing_packages(installed):
    return [p for p in DRIVER_PACKAGES if p not in installed]


def pick_profile(card):
    """A profile with an output for a card that is switched off, else None.
    Analog (speakers on the jack) first, then the highest priority."""
    if card.get("active_profile") != "off":
        return None
    best = None
    for name, p in (card.get("profiles") or {}).items():
        if name == "off" or not p.get("available", True) or not p.get("sinks"):
            continue
        key = ("analog" in name, p.get("priority", 0))
        if best is None or key > best[0]:
            best = (key, name)
    return best[1] if best else None


def real(sinks):
    return [s for s in sinks if s.get("name") != "auto_null"]


def needs_driver(sinks):
    return not real(sinks)


def volume_percent(sink):
    vals = []
    for ch in (sink.get("volume") or {}).values():
        try:
            vals.append(int(str(ch.get("value_percent", "0")).rstrip("%")))
        except ValueError:
            pass
    return max(vals) if vals else 0


def sink_fixes(sink):
    """(reason, command) pairs for one output."""
    name = sink["name"]
    out = []
    if sink.get("mute"):
        out.append((t("it was muted", "sesi kapalıydı"), ["pactl", "set-sink-mute", name, "0"]))
    if volume_percent(sink) < 10:
        out.append((t("its volume was almost zero", "ses seviyesi neredeyse sıfırdı"), ["pactl", "set-sink-volume", name, "60%"]))
    ports = sink.get("ports") or []
    active = next((p for p in ports if p.get("name") == sink.get("active_port")), None)
    if active and active.get("availability") == "not available":
        plugged = [p for p in ports if p.get("availability") == "available"]
        if plugged:
            out.append((t("its jack had nothing plugged in; switched to %s", "seçili girişte takılı bir şey yoktu; %s seçildi") % plugged[0].get("description", plugged[0]["name"]),
                        ["pactl", "set-sink-port", name, plugged[0]["name"]]))
    return out


def outputs(sinks, default):
    rows = []
    for s in real(sinks):
        port = next((p.get("description") for p in s.get("ports") or [] if p.get("name") == s.get("active_port")), "")
        label = s.get("description") or s["name"]
        if port and port not in label:
            label += " · " + port
        rows.append({"name": s["name"], "label": label, "default": s["name"] == default})
    rows.sort(key=lambda r: not r["default"])
    return rows


# ------------------------------------------------------------ running

def run(cmd, quiet=True):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
        return p.stdout if p.returncode == 0 else None
    except (OSError, subprocess.TimeoutExpired):
        return None


def do(reason, cmd):
    print("  ✓ " + reason)
    if subprocess.run(cmd, capture_output=True).returncode != 0:
        print("    " + t("(could not: %s)", "(yapılamadı: %s)") % " ".join(cmd))


def pactl_json(what):
    out = run(["pactl", "-f", "json", "list", what])
    try:
        return json.loads(out) if out else []
    except json.JSONDecodeError:
        return []


def ask(q, default=True):
    if not sys.stdin.isatty():
        return default
    a = input(q + (" [E/h] " if TR else " [Y/n] ")).strip().lower()
    return default if a == "" else a in ("e", "evet", "y", "yes")


def play(sink):
    if shutil.which("pw-play"):
        return subprocess.run(["pw-play", "--target", sink, SOUND]).returncode == 0
    if shutil.which("paplay"):
        return subprocess.run(["paplay", "-d", sink, SOUND]).returncode == 0
    return False


def main():
    auto = "--auto" in sys.argv
    print(t("Sound check", "Ses kontrolü"))

    # 1. Services.
    state = {s: (run(["systemctl", "--user", "is-active", s]) or "inactive").strip() for s in SERVICES}
    for cmd in service_fixes(state):
        do(t("started the sound services (%s)", "ses servisleri başlatıldı (%s)") % ", ".join(cmd[4:]), cmd)
    if not shutil.which("pactl"):
        print(t("pactl is missing: sudo pacman -S libpulse pipewire-pulse", "pactl yok: sudo pacman -S libpulse pipewire-pulse"))
        return 1

    # 2. Cards switched off.
    for c in pactl_json("cards"):
        p = pick_profile(c)
        if p:
            desc = (c.get("properties") or {}).get("device.description", c.get("name"))
            do(t("%s was switched off; turned on (%s)", "%s kapalıydı; açıldı (%s)") % (desc, p), ["pactl", "set-card-profile", c["name"], p])

    sinks = pactl_json("sinks")

    # 3. No output at all: drivers.
    if needs_driver(sinks):
        print(t("No sound output was found (only \"Dummy Output\"): the sound card's driver files are missing.",
                "Hiç ses çıkışı bulunamadı (sadece \"Dummy Output\"): ses kartının sürücü dosyaları eksik."))
        installed = set((run(["pacman", "-Qq"]) or "").split())
        missing = missing_packages(installed)
        if missing and not auto and ask(t("Install %s?", "%s kurulsun mu?") % " ".join(missing)):
            subprocess.run(["sudo", "pacman", "-S", "--needed", *missing])
            print(t("Restart the computer, then run this again.", "Bilgisayarı yeniden başlatıp bunu tekrar çalıştırın."))
        elif not missing:
            print(t("The packages are there; check the BIOS (onboard audio on) and `journalctl -b | grep -i snd`.",
                    "Paketler kurulu; BIOS'ta dahili sesin açık olduğuna bakın ve `journalctl -b | grep -i snd` çıktısına bakın."))
        return 1

    # 4. Muted / silent / unplugged port, on every output.
    for s in real(sinks):
        for reason, cmd in sink_fixes(s):
            do("%s: %s" % (s.get("description", s["name"]), reason), cmd)

    # 5. The right output: play on each, keep the one heard.
    default = (run(["pactl", "get-default-sink"]) or "").strip()
    rows = outputs(sinks, default)
    print()
    print(t("Outputs:", "Çıkışlar:"))
    for i, r in enumerate(rows, 1):
        print("  %d. %s%s" % (i, r["label"], t("  (in use)", "  (kullanımda)") if r["default"] else ""))
    if auto:
        return 0
    print()
    for r in rows:
        print(t("Playing on: ", "Çalınıyor: ") + r["label"])
        play(r["name"])
        if ask(t("Did you hear it from your speaker?", "Hoparlörden duydunuz mu?"), default=False):
            if not r["default"]:
                do(t("%s is now the output", "%s artık ses çıkışı") % r["label"], ["pactl", "set-default-sink", r["name"]])
                for line in (run(["pactl", "list", "short", "sink-inputs"]) or "").splitlines():
                    run(["pactl", "move-sink-input", line.split()[0], r["name"]])
            print(t("Done: the sound goes there now.", "Tamam: ses artık oradan çıkıyor."))
            return 0
    print(t("None was heard. Check the cable (speakers: the green jack at the back), the speaker's own power and volume knob, and that HDMI/DisplayPort monitor speakers are not muted in the monitor's menu.",
            "Hiçbirinden duyulmadı. Kabloya bakın (hoparlör: arkadaki yeşil giriş), hoparlörün kendi açma düğmesine ve ses ayarına, monitör hoparlörüyse monitörün menüsünde sesin kapalı olmadığına bakın."))
    return 1


if __name__ == "__main__":
    sys.exit(main())
