"""Brushes for Cornerfield's pictures. Every colour is one of Tessera's apollo palette."""
import math, random
from PIL import Image

HEX = open('../../tessera/palettes/apollo.hex').read().split()
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
NAMES = """b0 b1 b2 b3 b4 b5 g0 g1 g2 g3 g4 g5 w0 w1 w2 w3 w4 w5 o0 o1 o2 o3 o4 o5
r0 r1 r2 r3 r4 r5 p0 p1 p2 p3 p4 p5 k0 k1 k2 k3 k4 k5 k6 k7 k8 k9""".split()
C = {n: rgb(h) for n, h in zip(NAMES, HEX)}        # b blue, g green, w wood, o orange, r red, p purple, k grey
NAME = {v: k for k, v in C.items()}
RAMPS = ['b0 b1 b2 b3 b4 b5', 'g0 g1 g2 g3 g4 g5', 'o0 w0 w1 w2 w3 w4 w5', 'r1 r2 r3 r4 r5 o4 o5', 'p0 p1 p2 p3 p4 p5', 'k1 k2 k3 k4 k5 k6 k7 k8 k9', 'o0 o1 o2 o3 o4 o5']
DARKER = {}
for ramp in RAMPS:
    r = ramp.split()
    for i, n in enumerate(r): DARKER.setdefault(n, r[max(i - 2, 0)])

def new(w, h): return Image.new('RGBA', (w, h))

def put(im, x, y, c):
    x, y = int(x), int(y)
    if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((x, y), C[c] if isinstance(c, str) else c)

def at(im, x, y):
    return im.getpixel((x, y)) if 0 <= x < im.width and 0 <= y < im.height else (0, 0, 0, 0)

def rect(im, x, y, w, h, c):
    for j in range(h):
        for i in range(w): put(im, x + i, y + j, c)

def line(im, x0, y0, x1, y1, c):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(int(n) + 1): put(im, round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)

def rows(im, x, y, text, key):
    for j, row in enumerate(text.split('\n')):
        for i, ch in enumerate(row):
            if ch in key: put(im, x + i, y + j, key[ch])

def ball(im, cx, cy, rx, ry, ramp, seed=0, light=(-.5, -.75)):
    """A lit round thing: ramp is dark to light."""
    ramp = ramp.split()
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x - cx) / (rx + .3), (y - cy) / (ry + .3)
            if dx * dx + dy * dy > 1: continue
            v = .5 + .55 * (dx * light[0] + dy * light[1])
            put(im, x, y, ramp[max(0, min(len(ramp) - 1, int(v * len(ramp))))])

def leaf(im, x, y, ang, length, fat, ramp):
    """A leaf from its stalk outward; ang in degrees, 0 is right, 90 is up. Light on the upper half, a vein if it's big."""
    lo, mid, hi = ramp.split()
    a = math.radians(ang)
    ux, uy = math.cos(a), -math.sin(a)
    up = 1 if ux >= 0 else -1
    for j in range(-int(length + 2), int(length + 2) + 1):
        for i in range(-int(length + 2), int(length + 2) + 1):
            along = i * ux + j * uy
            side = (-i * uy + j * ux) * up              # above the vein is negative
            if along < 0 or along > length: continue
            t = along / length
            half = fat * math.sin(math.pi * min(t ** .75, 1)) + .35
            if abs(side) > half: continue
            c = hi if side < -.4 else mid if side < .6 else lo
            if fat >= 2.4 and abs(side) < .5 and .15 < t < .85: c = lo
            put(im, x + i, y + j, c)

def clump(im, cx, cy, rx, ry, ramp, rnd, leaves=1.0):
    """A ball of leaves: dark below, bright where the light falls, ragged at the edge."""
    ramp = ramp.split()
    n = len(ramp)
    lump = [rnd.uniform(-.13, .13) for _ in range(12)]
    def inside(x, y):
        dx, dy = (x - cx) / rx, (y - cy) / ry
        a = (math.atan2(dy, dx) / math.tau * 12) % 12
        i = int(a) % 12
        r = 1 + lump[i] + (lump[(i + 1) % 12] - lump[i]) * (a - int(a))
        return math.hypot(dx, dy) / r, dx, dy
    shade = lambda dx, dy: .47 - .3 * dx - .52 * dy
    for y in range(int(cy - ry * 1.3), int(cy + ry * 1.3) + 1):
        for x in range(int(cx - rx * 1.3), int(cx + rx * 1.3) + 1):
            d, dx, dy = inside(x, y)
            if d < 1: put(im, x, y, ramp[max(0, min(n - 1, int((shade(dx, dy) - .1) * n)))])
    STAMPS = [[(0, 0), (1, 0), (0, 1)], [(0, 0), (1, 0), (1, 1)], [(0, 0), (-1, 1), (0, 1)], [(0, 0), (1, 0), (2, 1), (1, 1)], [(0, 0), (0, 1), (-1, 0)]]
    for _ in range(int(rx * ry * .55 * leaves)):
        a, r = rnd.uniform(0, math.tau), math.sqrt(rnd.random()) * 1.04
        dx, dy = math.cos(a) * r, math.sin(a) * r
        v = shade(dx, dy) + rnd.uniform(-.2, .16)
        i = max(0, min(n - 1, int(v * n)))
        x, y = round(cx + dx * rx), round(cy + dy * ry)
        s = rnd.choice(STAMPS)
        for (i2, j2) in s: put(im, x + i2, y + j2, ramp[i])
        if i > 0 and rnd.random() < .5: put(im, x + s[-1][0], y + s[-1][1] + 1, ramp[max(i - 2, 0)])

def outline(im, c=None, below=True):
    """A line round it, in a darker shade of whatever it goes round."""
    src = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if src.getpixel((x, y))[3]: continue
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                if dy == -1 and not below: continue
                n = at(src, x + dx, y + dy)
                if n[3]:
                    put(im, x, y, c or DARKER[NAME[n]])
                    break
    return im

def strip(frames):
    w, h = frames[0].size
    s = new(w * len(frames), h)
    for i, f in enumerate(frames): s.paste(f, (i * w, 0))
    return s

def over(im, top, x=0, y=0): im.alpha_composite(top, (x, y))
