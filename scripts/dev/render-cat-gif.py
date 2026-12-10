# Renders assets/promo/sxm-cat.gif: the idle cat and the spinning logo side by side.
# Usage: python3 scripts/dev/render-cat-gif.py assets/promo/sxm-cat.gif  (needs Pillow and DejaVu Sans Mono)
import importlib.util, re, sys
from PIL import Image, ImageDraw, ImageFont
s = importlib.util.spec_from_file_location('c', __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.realpath(__file__)), '..', 'sxm-cat.py')); c = importlib.util.module_from_spec(s); s.loader.exec_module(c)
pal = c.DEFAULT_PALETTE
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf', 14)
cw, ch = 8, 17
BG = tuple(int(pal['bg'][i:i+2], 16) for i in (1, 3, 5))
tok = re.compile(r'\x1b\[([0-9;]*)m|(.)', re.S)
def draw(lines, img, x0, y0):
    d = ImageDraw.Draw(img)
    for r, line in enumerate(lines):
        fg, bg, col = (255, 255, 255), None, 0
        for m in tok.finditer(line):
            if m.group(1) is not None:
                p = [int(v) for v in m.group(1).split(';') if v]
                if p == [0] or not p: fg, bg = (255,255,255), None
                i = 0
                while i < len(p):
                    if p[i] == 38: fg = tuple(p[i+2:i+5]); i += 5
                    elif p[i] == 48: bg = tuple(p[i+2:i+5]); i += 5
                    else: i += 1
                continue
            chr_ = m.group(2); x, y = x0 + col * cw, y0 + r * ch
            if chr_ == '█': d.rectangle([x, y, x+cw-1, y+ch-1], fill=fg)
            elif chr_ == '▀':
                if bg: d.rectangle([x, y, x+cw-1, y+ch-1], fill=bg)
                d.rectangle([x, y, x+cw-1, y+ch//2-1], fill=fg)
            elif chr_ == '▄': d.rectangle([x, y+ch//2, x+cw-1, y+ch-1], fill=fg)
            elif chr_ != ' ': d.text((x, y), chr_, font=font, fill=fg)
            col += 1
frames = []
cols, rows = 46, 24
for k in range(72):
    t = 3.0 + k / 12.0
    img = Image.new('RGB', (2 * cols * cw + 40, rows * ch + 20), BG)
    draw(c.render(c.idle_pose(t + 2.2), cols, rows, pal), img, 10, 10)
    draw(c.spin_frame((k * 5 + 25) % 360, cols, rows, pal), img, cols * cw + 30, 10)
    frames.append(img)
frames[0].save(sys.argv[1], save_all=True, append_images=frames[1:], duration=83, loop=0, optimize=True)
