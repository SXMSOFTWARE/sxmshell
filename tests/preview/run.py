#!/usr/bin/env python3
"""SxMshell preview / smoke test without Hyprland or Quickshell.

Loads the real shell QML against stub Quickshell modules (tests/preview/stubs)
with PySide6, composites every layer-shell window onto a fake 1920x1080
desktop, and saves a screenshot. Any QML error or warning fails the run.

    pip install PySide6
    python3 tests/preview/run.py --out preview.png [--state NAME] [--config my-config.json]
                                 [--scale 1] [--idle-frames N]

States are tests/preview/states/NAME.qml (run them all: tests/preview/all-states.sh).

This checks that every file compiles, imports resolve, bindings evaluate
without errors, and how things look. It does NOT exercise real Hyprland,
PipeWire, NetworkManager or BlueZ: that needs a real session (see INSTALL.md).
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))

ap = argparse.ArgumentParser()
ap.add_argument("--out", default="preview.png")
ap.add_argument("--state", default="")
ap.add_argument("--config", default="")
ap.add_argument("--scale", type=float, default=1.0)
ap.add_argument("--wait", type=int, default=1500)
ap.add_argument("--idle-frames", type=int, default=-1,
                help="after the screenshot, count frames drawn in 3 s; fail if more than N")
args = ap.parse_args()

os.environ["QT_SCALE_FACTOR"] = str(args.scale)
sys.path.insert(0, HERE)
import harness  # noqa: E402
from PySide6.QtCore import QMetaObject, QTimer, QUrl  # noqa: E402
from PySide6.QtQml import QQmlComponent, QQmlEngine  # noqa: E402
from PySide6.QtQuick import QQuickItem  # noqa: E402

h = harness.start(config=args.config)
app, engine, desktop, problems = h.app, h.engine, h.desktop, h.problems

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


def start_when_seeded(waited=0):
    # States clear or count notifications, so they start only after the
    # sample notifications have arrived (a slow first frame can delay them).
    stub = h.engine.singletonInstance("Quickshell", "StubDesktop") if hasattr(h.engine, "singletonInstance") else None
    server = stub.property("notificationServer") if stub is not None else None
    if (server is None or not server.property("seeded")) and waited < 5000:
        QTimer.singleShot(50, lambda: start_when_seeded(waited + 50))
        return
    if os.environ.get("SXM_DEBUG_SEED"):
        print(f"seeded after {waited} ms (server found: {server is not None})")
    QTimer.singleShot(250, apply_state)


QTimer.singleShot(50, start_when_seeded)
rc = app.exec()
h.cleanup()
sys.exit(rc)
