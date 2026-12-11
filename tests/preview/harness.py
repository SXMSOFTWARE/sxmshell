"""Shared setup for the preview tools (run.py, promo/promo.py).

Builds a qs.* module tree from the repository like Quickshell does, loads the
fake desktop (Preview.qml) and the real shell against the stub Quickshell
modules, and collects every QML warning in `problems`.

    import harness
    h = harness.start(config="my-config.json")
    ... h.app, h.engine, h.desktop, h.problems ...
    h.cleanup()
"""
import json
import os
import re
import shutil
import sys
import subprocess
import tempfile
from types import SimpleNamespace

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))

# Animations only advance in an exposed window: run under a real display or
# `xvfb-run`; "offscreen" works too but freezes animations at their start.
if not os.environ.get("DISPLAY") and not os.environ.get("WAYLAND_DISPLAY"):
    os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ["QML_XHR_ALLOW_FILE_READ"] = "1"
os.environ.setdefault("QT_SCALE_FACTOR", "1")

from PySide6.QtCore import QUrl, qInstallMessageHandler, QtMsgType, QSize  # noqa: E402
from PySide6.QtGui import QGuiApplication, QIcon  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuick import QQuickImageProvider  # noqa: E402


class IconProvider(QQuickImageProvider):
    def __init__(self):
        super().__init__(QQuickImageProvider.Pixmap)

    def requestPixmap(self, name, size, requested):
        icon = QIcon.fromTheme(name.split("?")[0])
        w = requested.width() if requested.width() > 0 else 64
        if icon.isNull():
            icon = QIcon.fromTheme("application-x-executable")
        return icon.pixmap(QSize(w, w))


def start(config=""):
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
    if config:
        shutil.copy(config, os.path.join(cfg_home, "sxmshell", "config.json"))
    else:
        # The preview desktop paints its own wallpaper; the shell's background
        # layer (wallpaper.backend "shell") would cover it and makes every
        # software-rendered frame several times slower. States about the
        # shell-drawn wallpaper switch it back on.
        with open(os.path.join(cfg_home, "sxmshell", "config.json"), "w") as fh:
            fh.write('{"wallpaper": {"backend": "swww"}, "performance": {"batterySaver": false}}\n')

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

    app = QGuiApplication(sys.argv)
    engine = QQmlApplicationEngine()
    engine.addImageProvider("icon", IconProvider())
    engine.addImportPath(os.path.join(HERE, "stubs"))
    engine.addImportPath(build)

    stub_desktop_setup = {
        "HOME": "/home/sxm",
        "USER": "sxm",
        "XDG_CONFIG_HOME": cfg_home,
        "XDG_STATE_HOME": os.path.join(build, "state"),
        "HYPRLAND_INSTANCE_SIGNATURE": "preview",
        "SXM_TIME_SCALE": os.environ.get("SXM_TIME_SCALE", "1"),
    }

    # The widget catalog comes from the real scan script (built-in widgets
    # in the copied tree, third-party fixtures from the repository).
    catalog = subprocess.run(["sh", os.path.join(ROOT, "scripts", "widget-catalog.sh"), os.path.join(qs, "modules", "widgets"),
                              os.path.join(HERE, "fixtures", "widgets")], capture_output=True, text=True).stdout

    engine.load(QUrl.fromLocalFile(os.path.join(HERE, "Preview.qml")))
    if not engine.rootObjects():
        raise RuntimeError("Preview.qml failed to load")
    desktop = engine.rootObjects()[-1]

    # Configure the StubDesktop singleton, then create the shell.
    engine.loadData(("""
    import QtQuick
    import Quickshell
    QtObject {
        Component.onCompleted: {
            StubDesktop.env = %s;
            StubDesktop.shellDir = %s;
            StubDesktop.repoDir = %s;
            StubDesktop.widgetCatalog = %s;
        }
    }
    """ % (json.dumps(stub_desktop_setup), json.dumps(qs), json.dumps(ROOT), json.dumps(catalog))).encode())

    shell_url = QUrl.fromLocalFile(os.path.join(qs, "shell.qml"))
    engine.load(shell_url)

    def cleanup():
        shutil.rmtree(build, ignore_errors=True)

    return SimpleNamespace(app=app, engine=engine, desktop=desktop, problems=problems, build=build,
                           cleanup=cleanup, handler=handler)
