#!/usr/bin/env python3
"""Render an SVG to square PNGs (transparent, centred).

    python3 scripts/dev/render-png.py assets/logo/sxm-cat.svg assets/logo/png/sxm-cat 32 64 128 256 512
writes assets/logo/png/sxm-cat-32.png ... (needs PySide6).
"""
import os
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QRectF, Qt  # noqa: E402
from PySide6.QtGui import QGuiApplication, QImage, QPainter  # noqa: E402
from PySide6.QtSvg import QSvgRenderer  # noqa: E402

src, prefix, *sizes = sys.argv[1:]
app = QGuiApplication([])
r = QSvgRenderer(src)
vb = r.viewBoxF()
os.makedirs(os.path.dirname(prefix) or ".", exist_ok=True)
for s in map(int, sizes or ["256"]):
    img = QImage(s, s, QImage.Format_ARGB32_Premultiplied)
    img.fill(Qt.transparent)
    p = QPainter(img)
    p.setRenderHint(QPainter.Antialiasing)
    scale = s / max(vb.width(), vb.height())
    w, h = vb.width() * scale, vb.height() * scale
    r.render(p, QRectF((s - w) / 2, (s - h) / 2, w, h))
    p.end()
    img.save(f"{prefix}-{s}.png")
    print(f"{prefix}-{s}.png")
