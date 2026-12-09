#!/usr/bin/env python3
"""SxMshell preview / smoke test without Hyprland or Quickshell.

Loads the real shell QML against stub Quickshell modules (tests/preview/stubs)
with PySide6, composites every layer-shell window onto a fake 1920x1080
desktop, and saves a screenshot. Any QML error or warning fails the run.

    pip install PySide6
    python3 tests/preview/run.py --out preview.png [--state launcher|controlcenter|network|bluetooth|audio]
                                 [--config my-config.json] [--scale 1]

This checks that every file compiles, imports resolve, bindings evaluate
without errors, and how things look. It does NOT exercise real Hyprland,
PipeWire, NetworkManager or BlueZ: that needs a real session (see INSTALL.md).
"""
import argparse
import json
import os
import re
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))

ap = argparse.ArgumentParser()
ap.add_argument("--out", default="preview.png")
ap.add_argument("--state", default="")
ap.add_argument("--config", default="")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--wait", type=int, default=1500)
ap.add_argument("--idle-frames", type=int, default=-1,
                help="after the screenshot, count frames drawn in 3 s; fail if more than N")
args = ap.parse_args()

# Animations only advance in an exposed window: run under a real display or
# `xvfb-run`; "offscreen" works too but freezes animations at their start.
if not os.environ.get("DISPLAY") and not os.environ.get("WAYLAND_DISPLAY"):
    os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ["QML_XHR_ALLOW_FILE_READ"] = "1"
os.environ["QT_SCALE_FACTOR"] = str(args.scale)

from PySide6.QtCore import QTimer, QUrl, qInstallMessageHandler, QtMsgType, QSize, Qt  # noqa: E402
from PySide6.QtGui import QGuiApplication, QIcon, QPixmap, QFontDatabase  # noqa: E402
from PySide6.QtCore import QMetaObject  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine, QQmlComponent, QQmlEngine  # noqa: E402
from PySide6.QtQuick import QQuickImageProvider, QQuickItem  # noqa: E402

# --- build a qs.* module tree like Quickshell does ---------------------------
build = tempfile.mkdtemp(prefix="sxm-preview-")
qs = os.path.join(build, "qs")
shutil.copytree(ROOT, qs, ignore=shutil.ignore_patterns(".git", "tests", "docs", "*.md", "*.png"))
for d, _dirs, files in os.walk(qs):
    rel = os.path.relpath(d, build).replace(os.sep, ".")
    lines = [f"module {rel}"]
    for f in sorted(files):
        if f.endswith(".qml") and f[0].isupper():
            name = f[:-4]
            with open(os.path.join(d, f), encoding="utf-8") as fh:
                singleton = re.search(r"^pragma Singleton", fh.read(), re.M)
            lines.append(f"{'singleton ' if singleton else ''}{name} 1.0 {f}")
    with open(os.path.join(d, "qmldir"), "w") as fh:
        fh.write("\n".join(lines) + "\n")

# Config dir: optional preview config
cfg_home = os.path.join(build, "config")
os.makedirs(os.path.join(cfg_home, "sxmshell"))
if args.config:
    shutil.copy(args.config, os.path.join(cfg_home, "sxmshell", "config.json"))

problems = []


def handler(mode, ctx, msg):
    if msg.startswith("[stub]"):
        return
    level = {QtMsgType.QtDebugMsg: "debug", QtMsgType.QtInfoMsg: "info", QtMsgType.QtWarningMsg: "warning",
             QtMsgType.QtCriticalMsg: "error", QtMsgType.QtFatalMsg: "fatal"}.get(mode, "?")
    text = msg.replace(build + "/qs/", "").replace("file://", "")
    print(f"[{level}] {text}", file=sys.stderr)
    if level in ("warning", "error", "fatal"):
        problems.append(text)


qInstallMessageHandler(handler)

QIcon.setThemeSearchPaths(["/usr/share/icons", os.path.expanduser("~/.local/share/icons")])
QIcon.setFallbackThemeName("hicolor")
QIcon.setThemeName("Papirus-Dark")


class IconProvider(QQuickImageProvider):
    def __init__(self):
        super().__init__(QQuickImageProvider.Pixmap)

    def requestPixmap(self, name, size, requested):
        icon = QIcon.fromTheme(name.split("?")[0])
        w = requested.width() if requested.width() > 0 else 64
        if icon.isNull():
            icon = QIcon.fromTheme("application-x-executable")
        return icon.pixmap(QSize(w, w))


app = QGuiApplication(sys.argv)
engine = QQmlApplicationEngine()
engine.addImageProvider("icon", IconProvider())
engine.addImportPath(os.path.join(HERE, "stubs"))
engine.addImportPath(build)

# Preview environment
engine.loadData(b"""
import QtQuick
import Quickshell
QtObject {}
""")
stub_desktop_setup = {
    "HOME": "/home/sxm",
    "USER": "sxm",
    "XDG_CONFIG_HOME": cfg_home,
    "XDG_STATE_HOME": os.path.join(build, "state"),
    "HYPRLAND_INSTANCE_SIGNATURE": "preview",
    "SXM_TIME_SCALE": os.environ.get("SXM_TIME_SCALE", "1"),
}

engine.load(QUrl.fromLocalFile(os.path.join(HERE, "Preview.qml")))
if not engine.rootObjects():
    print("Preview.qml failed to load", file=sys.stderr)
    sys.exit(2)
desktop = engine.rootObjects()[-1]

# Configure the StubDesktop singleton, then create the shell.
setup = engine.rootContext()
init = engine.loadData(("""
import QtQuick
import Quickshell
QtObject {
    Component.onCompleted: {
        StubDesktop.env = %s;
        StubDesktop.shellDir = %s;
    }
}
""" % (json.dumps(stub_desktop_setup), json.dumps(qs))).encode())

shell_url = QUrl.fromLocalFile(os.path.join(qs, "shell.qml"))
engine.load(shell_url)

# --- states ------------------------------------------------------------------
# --state NAME loads tests/preview/states/NAME.qml: an object with `function
# run()`, optionally `grabAt` / `finishAt` (ms after run()). An Item is placed
# on top of the fake desktop. States report failed checks with console.warn,
# which fails the run like any other QML warning; a state with a `checked`
# property must set it to true, or the run fails (no vacuous passes).
state_obj = None
state_comp = None


def apply_state():
    global state_obj, state_comp
    grab_at, finish_at = args.wait, args.wait
    if args.state:
        f = os.path.join(HERE, "states", args.state + ".qml")
        if not os.path.exists(f):
            print(f"unknown state: {args.state}", file=sys.stderr)
            app.exit(2)
            return
        comp = state_comp = QQmlComponent(engine, QUrl.fromLocalFile(f))
        state_obj = comp.create()
        if state_obj is None:
            problems.append(comp.errorString())
        else:
            # Keep the JS garbage collector away from the state object.
            QQmlEngine.setObjectOwnership(state_obj, QQmlEngine.CppOwnership)
            if isinstance(state_obj, QQuickItem):
                state_obj.setParentItem(desktop.contentItem())
            QMetaObject.invokeMethod(state_obj, "run")
            mo = state_obj.metaObject()
            g = state_obj.property("grabAt") if mo.indexOfProperty("grabAt") >= 0 else 0
            fa = state_obj.property("finishAt") if mo.indexOfProperty("finishAt") >= 0 else 0
            if g:
                grab_at = int(g)
            finish_at = max(grab_at, int(fa or 0))
    desktop.adopt()
    QTimer.singleShot(grab_at, shoot)
    if args.idle_frames >= 0:
        QTimer.singleShot(grab_at + 100, start_idle_count)
        finish_at = max(finish_at, grab_at + 100 + IDLE_WINDOW)
    QTimer.singleShot(finish_at + 50, finish)


# --- idle check ----------------------------------------------------------------
# An idle desktop should not redraw: count frames for IDLE_WINDOW ms.
IDLE_WINDOW = 3000
idle = {"frames": 0, "counting": False, "done": False}


def on_frame():
    if idle["counting"]:
        idle["frames"] += 1


def start_idle_count():
    desktop.frameSwapped.connect(on_frame)
    idle["counting"] = True
    QTimer.singleShot(IDLE_WINDOW, stop_idle_count)


def stop_idle_count():
    idle["counting"] = False
    idle["done"] = True
    n = idle["frames"]
    print(f"idle: {n} frames in {IDLE_WINDOW} ms (limit {args.idle_frames})")
    if n > args.idle_frames:
        problems.append(f"idle check: {n} frames drawn in {IDLE_WINDOW} ms, limit {args.idle_frames}")
        print(f"[error] {problems[-1]}", file=sys.stderr)


def shoot():
    desktop.adopt()
    img = desktop.grabWindow()
    img.save(args.out)
    print(f"saved {args.out} ({img.width()}x{img.height()})")


def finish():
    if args.idle_frames >= 0 and not idle["done"]:
        QTimer.singleShot(100, finish)
        return
    # States that declare `checked` must have run their checks by now.
    if state_obj is not None and state_obj.metaObject().indexOfProperty("checked") >= 0 and not state_obj.property("checked"):
        problems.append(f"state {args.state}: checks did not run before finishAt")
        print(f"[error] {problems[-1]}", file=sys.stderr)
    if problems:
        print(f"\n{len(problems)} QML warning(s)/error(s)", file=sys.stderr)
        app.exit(1)
    else:
        print("no QML warnings")
        app.exit(0)


QTimer.singleShot(300, apply_state)
rc = app.exec()
shutil.rmtree(build, ignore_errors=True)
sys.exit(rc)
