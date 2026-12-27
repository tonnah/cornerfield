"""The island and everything standing on it. The picture is 240x176; places must match src/game.odin."""
from kit import *
W, H = 240, 176
LIP = 145                                   # the grass ends here and the earth's face begins
GX, GY, TW, TH, COLS, ROWS = 62, 90, 24, 17, 5, 3

def top_edge(x):                            # where the grass begins at the back
    return 76 + (max(0, 14 - x) ** 2) * .09 + (max(0, x - 226) ** 2) * .09 + math.sin(x * .21) * 1.2 + math.sin(x * .083 + 1) * 1.6

def island():
    rnd = random.Random(3)
    im = new(W, H)
    # the face of the earth: layers, stones, roots
    for x in range(2, 238):
        low = 175 - (max(0, 8 - x) ** 2) * .12 - (max(0, x - 232) ** 2) * .12
        for y in range(LIP - 6, int(low) + 1):
            d = y - LIP + math.sin(x * .11) * 1.7 + math.sin(x * .29 + 2) * .9
            c = 'w1' if d < 9 else 'w0' if d < 20 else 'o0'
            if rnd.random() < .07: c = {'w1': 'w0', 'w0': 'o0', 'o0': 'r0'}[c]
            if rnd.random() < .035 and d < 20: c = {'w1': 'w2', 'w0': 'w1'}.get(c, c)
            if x in (2, 3, 236, 237): c = 'o0'
            put(im, x, y, c)
    for x, y, r in ((9, 164, 3), (56, 170, 2.2), (228, 168, 3.2), (234, 158, 1.6), (4, 155, 1.6), (232, 172, 1.4)):
        ball(im, x, y, r, r * .75, 'k4 k5 k6 k7')
    # the grass on top
    for x in range(1, 239):
        for y in range(int(top_edge(x)), LIP + 1):
            v = math.sin(x * .07 + y * .11) + math.sin(x * .031 - y * .17 + 2) + rnd.uniform(-.5, .5)
            put(im, x, y, 'g3' if v > .75 else 'g2' if v > -1.3 else 'g1')
    # shade under the hedge and by the back edge
    for x in range(1, 239):
        for y in range(int(top_edge(x)), 90):
            if rnd.random() < (92 - y) / 12: put(im, x, y, 'g1')
    # tufts
    for _ in range(420):
        x, y = rnd.randrange(3, 237), rnd.randrange(82, LIP - 1)
        c = rnd.choice(('g3', 'g3', 'g4', 'g1'))
        put(im, x, y, c); put(im, x, y - 1, c)
        if rnd.random() < .4: put(im, x + 1, y, 'g1')
        if c == 'g4': put(im, x, y - 1, 'g5' if rnd.random() < .3 else 'g4')
    # the lip: a bright edge with blades hanging over the earth
    for x in range(1, 239):
        n = 2 + int(abs(math.sin(x * .9) + math.sin(x * .37)) * 1.8) + rnd.randrange(2)
        for k in range(n): put(im, x, LIP + k, 'g3' if k < 1 else 'g2' if k < n - 1 else 'g1')
        put(im, x, LIP + n, 'o0')
        put(im, x, LIP - 1, 'g4' if rnd.random() < .7 else 'g3')
        if rnd.random() < .12: put(im, x, LIP - 2, 'g5')
    # stepping stones from the stall to the beds
    for x, y in ((186, 137), (193, 141), (181, 143), (60, 143), (52, 141)):
        ball(im, x, y, 3.4, 1.7, 'w2 w3 w4 w5'); 
        for i in range(-3, 4): put(im, x + i, y + 2, 'g1')
    # flowers, thick along the edges and none on the beds
    for _ in range(120):
        x, y = rnd.randrange(5, 235), rnd.randrange(86, LIP - 1)
        if GX - 3 < x < GX + COLS * TW + 3 and GY - 3 < y < GY + ROWS * TH + 1: continue
        a, b = rnd.choice((('k9', 'o5'), ('p5', 'o5'), ('o5', 'o3'), ('b5', 'k9'), ('p4', 'p5')))
        if rnd.random() < .5: rows(im, x - 1, y - 1, '.a.\naba\n.a.', {'a': a, 'b': b})
        else: put(im, x, y, a)
        put(im, x, y + 2, 'g1')
    return im

def hedge():
    """Behind the beds: bushes with roses, ferns, a crooked fence they have grown over."""
    rnd = random.Random(12)
    im = new(W, H)
    for x in range(52, 190, 11):
        clump(im, x + rnd.uniform(-2, 2), 78 + rnd.uniform(-3, 1), rnd.uniform(8, 11), rnd.uniform(7, 10), 'g0 g1 g1 g2 g3', rnd)
    outline(im, 'g0', below=False)
    for x in range(58, 188, 9):
        t = 75 + round(math.sin(x) * 1.2)
        rect(im, x, t, 4, 14, 'w4'); rect(im, x + 3, t + 1, 1, 13, 'w2'); rect(im, x, t, 1, 13, 'w5'); put(im, x, t - 1, 'w5'); rect(im, x + 1, t - 2, 1, 2, 'w5'); rect(im, x + 2, t - 1, 1, 1, 'w3')
        rect(im, x, 89, 4, 1, 'g1')
    for x in range(56, 190):
        for y in (79, 85):
            if (x - 58) % 9 > 3: put(im, x, y, 'w4'); put(im, x, y + 1, 'w2')
    for x in (55, 72, 91, 104, 128, 149, 163, 187):
        clump(im, x, 86 + rnd.uniform(-2, 0), rnd.uniform(5, 8), rnd.uniform(4, 6.5), 'g0 g1 g2 g3 g4', rnd)
    for _ in range(34):
        x, y = rnd.randrange(48, 192), rnd.randrange(68, 88)
        if at(im, x, y)[3] and NAME.get(at(im, x, y), 'w')[0] == 'g':
            a, b = rnd.choice((('p5', 'p4'), ('p4', 'p3'), ('k9', 'p5'), ('r4', 'r3')))
            rows(im, x - 1, y - 1, 'aa.\nabb\n.b.', {'a': a, 'b': b})
    return im

def pond():
    base = new(W, H)
    ball(base, 30, 121, 23, 9, 'g1')
    rnd = random.Random(5)
    for k in range(26):                     # a ring of stones
        a = k / 26 * math.tau
        x, y = 30 + math.cos(a) * 22, 121 + math.sin(a) * 7.5
        r = rnd.uniform(1.8, 3)
        ball(base, x, y, r, r * .75, 'k4 k5 k6 k7' if rnd.random() < .75 else 'g1 g2 g3 g4')
    frames = []
    for f in range(8):
        im = new(W, H)
        for y in range(112, 130):
            for x in range(8, 53):
                d = math.hypot((x - 30) / 20.5, (y - 121) / 6.4)
                if d > 1: continue
                c = 'b1' if y < 117 + math.sin(x * .3) else 'b2' if d > .8 or y < 120 else 'b3'
                w = math.sin(x * .33 + y * 1.1 + math.sin(y * .7 + f / 8 * math.tau) * 1.6)
                if w > .93: c = 'b4' if y > 118 else 'b2'
                if w > .985 and y > 118: c = 'b5'
                put(im, x, y, c)
        for x, y, r, fl in ((20, 123, 4, 1), (39, 119, 3.2, 0)):
            bob = round(math.sin(f / 8 * math.tau + x) * .55)
            ball(im, x, y + bob + 1, r, r * .5, 'b1'); ball(im, x, y + bob, r, r * .5, 'g2 g3 g4')
            put(im, x + 1, y + bob, 'b2'); put(im, x + 2, y + bob, 'b2')
            if fl: rows(im, x - 3, y + bob - 4, '..p..\npwPwp\n.pPp.', {'p': 'p5', 'w': 'k9', 'P': 'p4'})
        frames.append(im)
    reeds = new(W, H)
    for x, h, l in ((9, 17, -1), (12, 22, 0), (15, 15, 1), (47, 14, 0), (50, 19, 1), (52, 12, 2)):
        y = 121 if x < 30 else 126
        line(reeds, x, y, x + l, y - h, 'g2'); line(reeds, x + 1, y, x + 1 + l * 2, y - h * .7, 'g3')
        if h > 14: rect(reeds, x + l - (l > 0), y - h - 1, 2, 5, 'w1'); rect(reeds, x + l - (l > 0), y - h - 1, 1, 4, 'w2')
    outline(reeds, 'g0', below=False)
    return base, frames, reeds

def tree():
    """64x96, foot at (30, 92). Trunk and three depths of leaves, for Tessera to sway."""
    rnd = random.Random(21)
    trunk = new(64, 96)
    for y in range(44, 93):
        w = 3.4 + max(0, y - 80) ** 1.45 * .16
        cx = 30 + math.sin(y * .07) * 1.6
        for x in range(round(cx - w), round(cx + w) + 1):
            u = (x - cx) / w + math.sin(y * .5 + x) * .16
            put(trunk, x, y, 'w3' if u < -.55 else 'w2' if u < .05 else 'w1' if u < .6 else 'w0')
    for x0, y0, x1, y1 in ((29, 60, 14, 46), (31, 57, 47, 42)):
        for k in (0, 1, 2): line(trunk, x0, y0 + k, x1, y1 + k, ('w2', 'w1', 'w0')[k])
    for x, y in ((27, 74), (33, 66)): ball(trunk, x, y, 1.2, 1.8, 'o0')
    for x in range(20, 42):                 # moss and grass at the foot
        if rnd.random() < .75: line(trunk, x, 93, x, 93 - rnd.randrange(1, 5), rnd.choice(('g2', 'g3', 'g1')))
    outline(trunk, 'o0', below=False)
    back, mid, front = new(64, 96), new(64, 96), new(64, 96)
    for x, y, r in ((14, 34, 12), (48, 32, 13), (31, 16, 14), (31, 40, 14)): clump(back, x, y, r, r * .85, 'g0 g0 g1 g1 g2', rnd)
    for x, y, r in ((21, 21, 12), (42, 21, 12), (11, 43, 9), (52, 42, 9), (31, 33, 12)): clump(mid, x, y, r, r * .82, 'g0 g1 g1 g2 g3', rnd)
    for x, y, r in ((29, 12, 9), (15, 31, 8.5), (45, 30, 9), (30, 26, 9), (22, 46, 7.5), (40, 45, 8)): clump(front, x, y, r, r * .8, 'g1 g2 g2 g3 g4 g5', rnd)
    for x, y in ((12, 28), (24, 14), (36, 24), (47, 34), (20, 44), (43, 47), (33, 9), (28, 32), (52, 25)):
        ball(front, x, y, 1.6, 1.6, 'r2 r3 r4'); put(front, x - 1, y - 1, 'o5')
    for im in (back, mid): outline(im, 'g0')
    return trunk, back, mid, front

def mill():
    """56x80, foot at (28, 76): a stone and timber wind pump; the blades turn at (28.5, 22.5)."""
    rnd = random.Random(2)
    t = new(56, 80)
    for y in range(26, 77):
        w = 7 + (y - 26) * .13
        for x in range(round(28 - w), round(28 + w) + 1):
            u = (x - 28) / w
            if y > 58:                      # stones
                row = (y - 58) // 5
                seam = (y - 58) % 5 == 0 or (x + row * 4) % 8 == 0
                c = 'k3' if seam else 'k7' if u < -.5 else 'k6' if u < .3 else 'k5'
            else:
                seam = (y - 26) % 6 == 0
                c = 'w2' if seam else 'w5' if u < -.45 else 'w4' if u < .35 else 'w3'
            put(t, x, y, c)
    rect(t, 24, 64, 8, 13, 'w0'); rect(t, 25, 65, 6, 12, 'w2'); line(t, 28, 65, 28, 76, 'w1'); put(t, 30, 71, 'o5')
    ball(t, 28, 45, 3, 3.4, 'w1'); ball(t, 28, 45, 2, 2.4, 'b1 b2 b3'); line(t, 28, 43, 28, 47, 'w1')
    for y in range(8, 28):                  # the cap
        w = (y - 6) * .62 if y < 24 else 11.5 - (y - 24) * .6
        for x in range(round(28 - w), round(28 + w) + 1):
            u = (x - 28) / max(w, 1)
            c = 'r5' if u < -.5 else 'r4' if u < .2 else 'r3' if u < .7 else 'r2'
            if (y + (x // 3) % 2) % 4 == 0: c = DARKER[c] if c != 'r2' else 'r1'
            put(t, x, y, c)
    for _ in range(26):                     # ivy
        x, y = rnd.randrange(17, 25), rnd.randrange(48, 76)
        if at(t, x, y)[3]: clump(t, x, y, 2, 1.7, 'g1 g2 g3', rnd, 1)
    outline(t, 'o0')
    for x in range(14, 43): line(t, x, 78, x, 78 - rnd.randrange(0, 4), rnd.choice(('g2', 'g3', 'g1')))
    b = new(56, 80)
    for k in range(4):
        a = k * math.pi / 2
        ux, uy = round(math.cos(a)), round(math.sin(a))
        vx, vy = -uy, ux
        for d in range(2, 22):
            put(b, 28 + ux * d, 22 + uy * d, 'w2')
            if d > 5:
                for s in range(1, 6):
                    frame = d in (6, 21) or s == 5
                    put(b, 28 + ux * d + vx * s, 22 + uy * d + vy * s, 'w3' if frame else 'k7' if d % 4 == 0 else 'k9')
    ball(b, 28, 22, 2, 2, 'w0 w1 w3')
    return t, b

def stall():
    """50x50, foot on row 47: the market, striped awning, crates of colour."""
    im = new(50, 50)
    rnd = random.Random(8)
    rect(im, 6, 14, 38, 24, 'o0'); rect(im, 8, 15, 34, 14, 'w0')
    for x in (5, 42): rect(im, x, 12, 3, 35, 'w3'); rect(im, x + 2, 12, 1, 35, 'w1'); rect(im, x, 12, 1, 35, 'w4')
    rect(im, 8, 21, 34, 1, 'w2')                                  # a shelf of jars
    for i, x in enumerate(range(10, 40, 5)):
        c = (('r3', 'r4'), ('o3', 'o5'), ('b2', 'b4'), ('p3', 'p5'), ('g2', 'g4'), ('r4', 'o4'))[i]
        rect(im, x, 17, 3, 4, c[0]); put(im, x, 18, c[1]); put(im, x, 17, 'w5'); put(im, x + 1, 17, 'w5'); put(im, x + 2, 17, 'w4')
    rect(im, 3, 30, 44, 3, 'w4'); rect(im, 3, 30, 44, 1, 'w5'); rect(im, 3, 33, 44, 14, 'w2')
    for x in range(3, 47, 6): line(im, x, 33, x, 46, 'w1')
    rect(im, 3, 33, 44, 1, 'w0')
    for i, x in enumerate((5, 19, 33)):                           # crates on the counter
        a, b, c = (('r3', 'r4', 'o5'), ('r4', 'r5', 'o5'), ('g2', 'g4', 'g5'))[i]
        for px, py in ((x + 2, 27), (x + 6, 27), (x + 9, 27), (x + 4, 25), (x + 8, 25)): ball(im, px, py, 1.7, 1.7, f'{a} {b}'); put(im, px - 1, py - 1, c)
        rect(im, x, 28, 12, 5, 'w3'); rect(im, x, 28, 12, 1, 'w5'); rect(im, x, 30, 12, 1, 'w1'); rect(im, x + 11, 28, 1, 5, 'w1')
    for x in range(1, 49):                                        # the awning
        s = ((x - 1) // 6) % 2
        for y in range(3, 14):
            if x < 1 + (13 - y) * .35 or x > 48 - (13 - y) * .35: continue
            c = ('r4', 'k9')[s] if y < 7 else ('r3', 'k8')[s] if y < 12 else ('r2', 'k7')[s]
            put(im, x, y, c)
        if (x - 1) % 6 not in (0, 5): put(im, x, 14, ('r3', 'k8')[s]); 
        if (x - 1) % 6 in (2, 3): put(im, x, 15, ('r2', 'k7')[s])
    outline(im, 'o0')
    for x in range(1, 49): line(im, x, 48, x, 48 - rnd.randrange(0, 4), rnd.choice(('g2', 'g3', 'g1')))
    return im

DRY = [('w3', 'w2', 'w1'), ('w2', 'o2', 'w0'), ('o2', 'w1', 'o1'), ('w1', 'w0', 'o0'), ('w1', 'o0', 'r0')]
WET = [('w1', 'w1', 'w0'), ('o2', 'w1', 'o1'), ('w1', 'w0', 'o0'), ('w0', 'o0', 'r0'), ('p1', 'p0', 'r0')]
def bed(level, wet):
    rnd = random.Random(level)
    hi, mid, lo = (WET if wet else DRY)[level]
    im = new(TW, TH)
    for y in range(TH - 1):
        for x in range(TW):
            if (x in (0, TW - 1) and y in (0, TH - 2)): continue
            k = (y + round(math.sin(x * .5 + y // 5) * .6)) % 5
            c = hi if k == 1 else mid if k in (0, 2) else lo if k == 4 else mid
            if rnd.random() < .1: c = rnd.choice((hi, mid, lo))
            put(im, x, y, c)
    for x in range(1, TW - 1): put(im, x, TH - 1, 'g0' if rnd.random() < .5 else 'g1'); put(im, x, 0, lo)
    for y in range(1, TH - 2): put(im, 0, y, lo); put(im, TW - 1, y, lo)
    for _ in range(5):                       # grass creeping in
        x = rnd.randrange(1, TW - 1); put(im, x, TH - 2, 'g3'); put(im, x, TH - 1, 'g2')
    if wet:
        for _ in range(5): x, y = rnd.randrange(2, TW - 4), rnd.choice((1, 6, 11)); put(im, x, y, 'b2' if level < 3 else 'b1'); put(im, x + 1, y, 'b3' if level < 2 else 'b2')
    return im

def mulch(level):
    im = new(TW, TH); rnd = random.Random(40)
    for _ in range(level * 11):
        x, y, d = rnd.randrange(1, TW - 4), rnd.randrange(2, TH - 3), rnd.choice((-1, 0, 1))
        c = rnd.choice(('o4', 'o5', 'w4', 'w3'))
        line(im, x, y, x + 3, y + d, c); put(im, x + 3, y + d, 'o3')
    return im

def compost(level):
    im = new(TW, TH); rnd = random.Random(77)
    for _ in range(level * 3):
        x, y = rnd.randrange(2, TW - 3), rnd.randrange(2, TH - 3)
        c = rnd.choice((('g3', 'g2'), ('k9', 'k7'), ('p4', 'p3'), ('g4', 'g2')))
        put(im, x, y, c[0]); put(im, x + 1, y, c[1])
    if level >= 2: rows(im, 4, 11, 'p.pp\n.p..', {'p': 'p5'})
    if level >= 3: rows(im, 15, 5, 'pp.\n.pp', {'p': 'p5'})
    return im

def wild(v):
    """24x24 of meadow over a bed that is not yours yet."""
    rnd = random.Random(60 + v); im = new(TW, 26)
    clump(im, 7 + v * 4, 19, 6, 4, 'g0 g1 g2 g3', rnd); clump(im, 17 - v * 3, 14, 5, 3.4, 'g1 g1 g2 g3', rnd)
    for _ in range(15):
        x, h, y = rnd.randrange(1, TW - 1), rnd.randrange(4, 10), rnd.randrange(16, 25)
        line(im, x, y, x + rnd.randrange(-1, 2), y - h, rnd.choice(('g2', 'g3', 'g4', 'g1')))
    if v == 0: ball(im, 17, 20, 4, 3, 'k4 k5 k6 k7')
    for _ in range(4):
        x, y = rnd.randrange(2, TW - 3), rnd.randrange(7, 19)
        a, b = rnd.choice((('k9', 'o5'), ('p5', 'o5'), ('o5', 'o3'), ('b5', 'k9')))
        rows(im, x - 1, y - 1, '.a.\naba\n.a.', {'a': a, 'b': b})
    return im

def sprinkler(f):
    im = new(11, 14)
    rect(im, 5, 5, 1, 8, 'k5'); rect(im, 6, 5, 1, 8, 'k3'); rect(im, 3, 12, 6, 1, 'k4')
    w = (4, 3, 1, 3)[f]
    rect(im, 5 - w, 3, w * 2 + 2, 2, 'o3'); rect(im, 5 - w, 3, w * 2 + 2, 1, 'o5'); put(im, 5 - w, 2, 'k8'); put(im, 6 + w, 2, 'k8'); rect(im, 5, 1, 2, 2, 'o4')
    return outline(im, 'o0')

def snowed(sheet, w, ground=False):
    """What snow leaves on a finished picture: on every edge that looks up, on the bright leaves, in patches on the ground."""
    out = []
    for fx in range(0, sheet.width, w):
        f = sheet.crop((fx, 0, fx + w, sheet.height)); im = new(w, sheet.height)
        for y in range(sheet.height):
            for x in range(w):
                p = at(f, x, y)
                if p[3] < 255 or p not in NAME: continue
                n = NAME[p]
                bare = [at(f, x, y - k)[3] == 0 for k in (1, 2, 3)]
                if ground and y >= LIP + 3: continue
                if bare[0] or bare[1]: put(im, x, y, 'k9')
                elif bare[2]: put(im, x, y, 'k8')
                elif n in ('g4', 'g5'): put(im, x, y, 'k9')
                elif n == 'g3' and (x * 7 + y * 3) % 5 < 3: put(im, x, y, 'k8')
                elif ground and y > 88 and n[0] == 'g':
                    v = math.sin(x * .13 + y * .31) + math.sin(x * .071 - y * .23 + 1) + math.sin(x * .9 + y * 1.7) * .35
                    if v > -.75: put(im, x, y, 'k9' if v > -.1 else 'k8')
        out.append(im)
    return out

def cloud():
    im = new(72, 28); 
    for x, y, r in ((14, 18, 9), (28, 13, 11), (44, 14, 11), (57, 19, 8), (36, 19, 10)): ball(im, x, y, r * 1.15, r * .8, 'k5 k6 k7 k8 k9', light=(-.35, -.9))
    return im

def hen():
    K = {'w': 'k9', 'l': 'k8', 's': 'k7', 'r': 'r4', 'R': 'r3', 'y': 'o4', 'e': 'k0'}
    stand = '.........rr..\n........rrr..\n........wwe..\nw.......wwwyy\nww.....wwwr..\nwwwwwwwwww...\n.wwwllwwww...\n.lwwwllwwl...\n..llwwwll....\n...llsl......'
    peck = '.............\n.............\n.............\nw............\nww...........\nwwwwwwwww....\n.wwwllwwww...\n.lwwwllwwwrr.\n..llwwwllwwer\n...llsl..wwy.\n..........y..'
    legs = ['....y.y......\n...yy.yy.....', '...y...y.....\n..yy...yy....', '.....y.......\n....yyy......']
    out = []
    for body, leg in ((stand, 0), (stand, 0), (stand, 1), (stand, 0), (stand, 2), (peck, 0), (peck, 0)):
        im = new(16, 16); bob = 1 if leg == 2 else 0
        rows(im, 1, 12, legs[leg], K); rows(im, 1, 2 - bob, body, K); out.append(outline(im, 'o1'))
    out[6] = out[5].copy(); put(out[6], 14, 13, 'g4')
    return out

def farmer():
    """24x26, boots on row 23, facing right. idle 0-1, walk 2-5, water 6-7, bend 8-9, sit 10-11, sleep 12-13."""
    K = {'h': 'o5', 'H': 'o4', 'D': 'o3', 'r': 'r4', 'R': 'r3', 'f': 'w5', 's': 'w4', 'e': 'k0', 'n': 'w3',
         'c': 'r4', 'C': 'r3', 'u': 'b3', 'U': 'b2', 'v': 'b1', 'g': 'o5', 'b': 'w1', 'B': 'w0'}
    head = '...hhhhH...\n..hhhhhHD..\n..rrrrrRR..\nhhhhhhhHHHD\n.DDDDDDDDD.\n..sffeffe..\n..sfffffn..\n...sffff...'
    torso = '.cucuuc.\ncCuuuuuc\ncCuguguc\n.UuuuuU.\n.Uuuuuu.\n.UuuuuU.'
    legs = {'stand': '.Uu.Uu.\n.Uu.Uu.\n.bb.bbb', 'a': '.Uu.Uuu\nUu...uu\nbb...bbb', 'pass': '..UuU..\n..UuU..\n..bbbb.', 'b': '.Uu.UU.\nUU...Uu\nBB...bbb'}
    def arm(im, x, y, x2, y2): line(im, x, y, x2, y2, 'r3'); line(im, x, y - 1, x2, y2 - 1, 'r4'); rect(im, x2, y2 - 1, 2, 2, 'w5')
    def make(leg='stand', dy=0):
        im = new(24, 26)
        rows(im, 7, 21, legs[leg], K); rows(im, 7, 15 + dy, torso, K); rows(im, 5, 7 + dy, head, K)
        return im
    out = []
    for dy in (0, 1):                                             # breathing
        im = make(dy=dy); arm(im, 9, 17 + dy, 9, 20 + dy); out.append(outline(im, 'o0'))
    for leg, dy, x in (('a', 0, 13), ('pass', -1, 10), ('b', 0, 7), ('pass', -1, 10)):
        im = make(leg, dy); arm(im, 10, 17 + dy, x, 19 + dy); out.append(outline(im, 'o0'))
    for t in (0, 1):                                              # with the can
        im = make(); arm(im, 10, 17, 15, 17)
        rect(im, 16, 15 + t, 5, 4, 'k6'); rect(im, 16, 15 + t, 5, 1, 'k8'); rect(im, 16, 18 + t, 5, 1, 'k5'); line(im, 21, 17 + t, 23, 15 + t * 3, 'k7'); rect(im, 17, 13 + t, 3, 1, 'k5')
        out.append(outline(im, 'o0'))
    for t in (0, 1):                                              # bent over the bed
        im = new(24, 26)
        rows(im, 5, 21, legs['stand'], K); rows(im, 5, 16, '.UuuuCc.\nUuuuucCc\nUuuuuucc\n.UuuuuU.\n.Uuuuu..', K)
        rows(im, 9, 9 + t, head, K); arm(im, 13, 18, 17, 21 + t); out.append(outline(im, 'o0'))
    for sleep in (0, 0, 1, 1):                                    # on the grass, legs out
        im = new(24, 26); t = len(out) % 2
        rows(im, 6, 17 + (t if sleep else 0), torso, K); rows(im, 4, 9 + t + sleep, head, K)
        if sleep: rows(im, 4, 14 + t, '.hhhhhHHD..\nhhhhhhHHHHD', K)       # the hat over the eyes
        rows(im, 8, 21, 'UuuuuuuB\nUUUuuuubb\n.UUUUUUbb', K); arm(im, 9, 19, 12, 20); out.append(outline(im, 'o0'))
    return out

def farmer_icon():
    im = new(16, 16); f = farmer()[0]
    im.paste(f.crop((3, 5, 19, 20)), (0, 1)); return im

def butterfly(f):
    im = new(9, 7); A = {'a': 'o4', 'b': 'o5', 'k': 'o0'}
    rows(im, 0, 0, ('aa...aa\nabakaba\nabbkbba\n.aakaa.\n.ab.ba.', '.a...a.\n.bakab.\n.bbkbb.\n..aka..\n..b.b..', '..a.a..\n..bkb..\n..bkb..\n..aka..\n...k...')[f], A)
    return im

def can():
    im = new(22, 18)
    rect(im, 9, 6, 10, 9, 'k6'); rect(im, 9, 6, 3, 9, 'k7'); rect(im, 17, 6, 2, 9, 'k5'); rect(im, 9, 6, 10, 1, 'k8'); rect(im, 9, 12, 10, 1, 'b2')
    for k in range(7): put(im, 8 - k, 11 - k, 'k7'); put(im, 8 - k, 12 - k, 'k5')
    rect(im, 0, 2, 3, 4, 'k8'); rect(im, 0, 2, 1, 4, 'b4')
    for x, y in ((11, 5), (11, 4), (12, 3), (13, 2), (14, 2), (15, 2), (16, 3), (17, 4), (18, 5), (19, 6), (20, 7), (20, 8), (20, 9), (19, 10)): put(im, x, y, 'k5')
    return outline(im, 'k1')

def icons():
    """16x16: tilth, mulch, compost, can, pump, sprinkler; then 9x9 in the same cells: size, sound, no sound, pin, no pin, off."""
    out = []
    im = new(16, 16)                                              # a fork in turned earth
    for x in (5, 8, 11): line(im, x, 7, x, 12, 'k7')
    rect(im, 5, 6, 7, 2, 'k6'); rect(im, 8, 0, 1, 6, 'w3'); rect(im, 7, 0, 3, 1, 'w4'); ball(im, 8, 14, 6.5, 2.4, 'o0 w0 w1 w2'); out.append(outline(im, 'k0'))
    im = new(16, 16); rnd = random.Random(1)                      # a bale of straw
    ball(im, 7.5, 9, 6.5, 5, 'o2 o3 o4 o5')
    for _ in range(16): x, y = rnd.randrange(2, 12), rnd.randrange(5, 13); line(im, x, y, x + 2, y + rnd.choice((-1, 1)), rnd.choice(('o5', 'o3', 'w5')))
    rect(im, 5, 4, 1, 11, 'r3'); rect(im, 10, 4, 1, 11, 'r3'); out.append(outline(im, 'k0'))
    im = new(16, 16)                                              # a heap with a worm
    ball(im, 7.5, 12, 7, 5, 'r0 o0 w0 w1'); rows(im, 3, 2, '..ppp...\n.p...p..\n.p..pp..\n.p......\n..pp....', {'p': 'p5'}); leaf(im, 10, 9, 50, 5, 1.6, 'g1 g2 g3'); put(im, 4, 11, 'k9'); put(im, 9, 13, 'r4'); out.append(outline(im, 'k0'))
    c = can().resize((22, 18)); im = new(16, 16)
    rect(im, 6, 6, 8, 8, 'k6'); rect(im, 6, 6, 2, 8, 'k8'); rect(im, 13, 6, 1, 8, 'k5'); rect(im, 6, 11, 8, 1, 'b3'); line(im, 5, 10, 1, 5, 'k7'); rect(im, 0, 4, 2, 2, 'k8'); 
    for x, y in ((8, 5), (8, 4), (9, 3), (10, 3), (11, 3), (12, 4), (12, 5)): put(im, x, y, 'k5')
    out.append(outline(im, 'k0'))
    im = new(16, 16)                                              # sails
    rows(im, 1, 1, '...ww.....w...\n...www...www..\n....ww..wwww..\n.....w.wwww...\n......kww.....\nww...kkk......\nwwwwwkkkwwwww.\n.....kkk...www\n....wwk.......\n..wwww.w......\n.wwww..ww.....\n..www...www...\n...w.....ww...', {'w': 'k9', 'k': 'r4'}); out.append(outline(im, 'k0'))
    im = new(16, 16); s = sprinkler(0); over(im, s, 2, 2)
    for x, y in ((0, 4), (1, 1), (4, 0), (10, 0), (13, 1), (14, 4)): put(im, x, y, 'b4'); put(im, x, y + 1, 'b3')
    out.append(im)
    K = {'x': 'w5'}
    for r in ('xxxx.....\nx........\nx..xxxxxx\nx..x....x\n...x....x\n...x....x\n...x....x\n...xxxxxx', '...x.....\n..xx..x..\nxxxx.x.x.\nxxxx...x.\nxxxx.x.x.\n..xx..x..\n...x.....', '...x.....\n..xx.....\nxxxx.x.x.\nxxxx..x..\nxxxx.x.x.\n..xx.....\n...x.....',
              '..xxxx...\n...xx....\n...xx....\n..xxxx...\n.xxxxxx..\n...x.....\n...x.....\n...x.....', '..xxxx...\n..x..x...\n..x..x...\n..x..x...\n.xxxxxx..\n.........\n.........', '....x....\n.x..x..x.\nx...x...x\nx...x...x\nx.......x\n.x.....x.\n..xxxxx..'):
        im = new(16, 16); rows(im, 0, 0, r, K); out.append(im)
    im = new(16, 16); rows(im, 0, 0, '...x.....\n.x...x...\n...xx....\nx.xxxx.x.\n..xxxxx..\n.xxxxxxx.\nxxxxxxxxx\n.xxxxxxx.', K)     # weather
    eye = new(16, 16)
    rows(eye, 0, 1, '.........\nx.......x\n.x.....x.\n..xxxxx..\n.x..x..x.\nx...x...x', K)                       # an eye that is shut
    return out + [farmer_icon(), im, eye]                         # 12, 13, 14
