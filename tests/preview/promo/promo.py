#!/usr/bin/env python3
"""Render the SxMshell promo video from the preview harness.

    xvfb-run -a -s "-screen 0 1920x1080x24" python3 tests/preview/promo/promo.py \
        --out assets/promo/sxmshell-promo.mp4

The shell runs against the stub modules with SXM_TIME_SCALE (default 4): every
animation and timer is that many times slower, so grabbing a frame every
1000/fps*scale ms gives smooth 30 fps footage even though a grab takes tens of
milliseconds. Timeline.qml is the script; frames are piped to ffmpeg.
"""
import argparse
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser()
ap.add_argument("--out", default="sxmshell-promo.mp4")
ap.add_argument("--scale", type=float, default=4.0)
ap.add_argument("--fps", type=int, default=30)
ap.add_argument("--config", default="")
ap.add_argument("--crf", type=int, default=21)
args = ap.parse_args()

os.environ["SXM_TIME_SCALE"] = str(args.scale)
sys.path.insert(0, os.path.dirname(HERE))
import harness  # noqa: E402
from PySide6.QtCore import QElapsedTimer, QMetaObject, QTimer, QUrl  # noqa: E402
from PySide6.QtGui import QImage  # noqa: E402
from PySide6.QtQml import QQmlComponent, QQmlEngine  # noqa: E402

h = harness.start(config=args.config)
app, engine, desktop = h.app, h.engine, h.desktop

W, H = 1920, 1080
slot_ms = 1000.0 / args.fps * args.scale
state = {"timeline": None, "comp": None, "frames": 0, "grab_ms": []}
clock = QElapsedTimer()
ffmpeg = None


def begin():
    global ffmpeg
    comp = QQmlComponent(engine, QUrl.fromLocalFile(os.path.join(HERE, "Timeline.qml")))
    tl = comp.create()
    if tl is None:
        print(comp.errorString(), file=sys.stderr)
        app.exit(2)
        return
    QQmlEngine.setObjectOwnership(tl, QQmlEngine.CppOwnership)
    state.update(timeline=tl, comp=comp)
    desktop.adopt()
    tl.setProperty("desktop", desktop)
    tl.setParentItem(desktop.contentItem())
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    ffmpeg = subprocess.Popen(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
         "-r", str(args.fps), "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", str(args.crf),
         "-pix_fmt", "yuv420p", "-movflags", "+faststart", args.out],
        stdin=subprocess.PIPE)
    QMetaObject.invokeMethod(tl, "run")
    clock.start()
    tick()


def tick():
    t0 = clock.elapsed()
    desktop.adopt()
    img = desktop.grabWindow().convertToFormat(QImage.Format_RGB888)
    data = bytes(img.constBits())[: W * H * 3]
    state["grab_ms"].append(clock.elapsed() - t0)
    # Fill every frame slot up to now with this image (keeps real timing even
    # if a grab is late).
    target = int(t0 / slot_ms) + 1
    while state["frames"] < target:
        ffmpeg.stdin.write(data)
        state["frames"] += 1
    total = state["timeline"].property("duration") * args.scale
    if t0 >= total:
        finish()
        return
    next_at = state["frames"] * slot_ms
    QTimer.singleShot(max(0, int(next_at - clock.elapsed())), tick)


def finish():
    ffmpeg.stdin.close()
    ffmpeg.wait()
    g = state["grab_ms"]
    late = sum(1 for x in g if x > slot_ms)
    print(f"{args.out}: {state['frames']} frames ({state['frames'] / args.fps:.1f} s), "
          f"grab avg {sum(g) / len(g):.0f} ms, max {max(g)} ms, {late} slower than a slot ({slot_ms:.0f} ms)")
    if h.problems:
        print(f"{len(h.problems)} QML warning(s) while recording", file=sys.stderr)
    app.exit(1 if h.problems else 0)


# Let the shell settle (startup notifications, layout files) before recording.
QTimer.singleShot(2500, begin)
rc = app.exec()
h.cleanup()
sys.exit(rc)
