"""Space: the rocket, a little planet from dead to alive, what is built there and what grows. Places must match src/space.odin."""
from kit import *
import world
W, H, LIP = world.W, world.H, world.LIP
TX, TY, TW, TH, COLS, ROWS = 12, 89, 24, 14, 9, 4

def noise(x, y): return math.sin(x * .083 + y * .19 + 1) + math.sin(x * .041 - y * .27 + 2) + math.sin(x * .21 + y * .11) * .5
def edge(x): return 81 + (max(0, 14 - x) ** 2) * .09 + (max(0, x - 226) ** 2) * .09 + math.sin(x * .13) * 1.5 + math.sin(x * .051 + 1) * 2

def planet(l):
    """0 is dust and craters, 4 is a meadow nobody on the farm has seen"""
    rnd = random.Random(21); im = new(W, H); share = (-9, -1.1, -.2, .8, 9)[l]
    for x0, h, w in ((52, 16, 13), (68, 24, 11), (84, 12, 15), (108, 19, 14), (127, 11, 16), (150, 21, 12), (168, 14, 14), (182, 23, 10)):    # rocks behind
        for x in range(x0 - w, x0 + w + 1):
            t = 1 - abs(x - x0) / w; top = 86 - h * t ** .8 - math.sin(x * 1.9) * 1.2
            for y in range(int(top), 90):
                green = l >= 3 and y < top + (3 if l == 3 else 6)
                c = ('g2' if x < x0 else 'g1') if green else ('p2' if x < x0 - 1 and (x * 3 + y) % 7 else 'p1') if y < 82 else 'p1'
                put(im, x, y, c)
    outline(im, 'p0', below=False)
    for x in range(2, 238):                                                                             # the face
        low = 175 - (max(0, 8 - x) ** 2) * .12 - (max(0, x - 232) ** 2) * .12
        for y in range(LIP - 6, int(low) + 1):
            d = y - LIP + math.sin(x * .11) * 1.7 + math.sin(x * .29 + 2) * .9
            c = 'k3' if d < 7 else 'p1' if d < 17 else 'p0'
            if rnd.random() < .08: c = {'k3': 'p1', 'p1': 'p0', 'p0': 'k1'}[c]
            put(im, x, y, 'p0' if x in (2, 3, 236, 237) else c)
    for x, y in ((8, 163), (57, 172), (234, 166)):                                                       # crystals in it
        for k, h in ((-2, 3), (0, 5), (2, 4)): line(im, x + k, y, x + k + k // 2, y - h, 'b4'); put(im, x + k, y - 1, 'b3'); put(im, x + k + k // 2, y - h, 'b5')
    for x in range(1, 239):                                                                             # the top
        for y in range(int(edge(x)), LIP + 1):
            v = noise(x, y) + rnd.uniform(-.35, .35)
            if v < share: c = 'g3' if v < share - 2.2 else 'g2' if v < share - .5 else 'g1'
            else: c = 'k5' if v > 1.5 else 'k4' if v > -.7 else 'k3'
            if y < edge(x) + 2: c = 'g1' if c[0] == 'g' else 'k3'
            put(im, x, y, c)
    if l < 3:
        for x, y, r in ((7, 104, 4), (30, 86, 6), (105, 86, 5), (172, 86, 4), (233, 122, 4), (6, 134, 3), (232, 98, 3)):
            ball(im, x, y, r, r * .45, 'k2'); ball(im, x, y + 1, r - 1, r * .3, 'k3')
            for i in range(-r, r + 1): put(im, x + i, round(y - r * .45 * math.sqrt(max(0, 1 - (i / r) ** 2))) - 1, 'k6')
    n = (60, 120, 220, 330, 460)[l]
    for _ in range(n):
        x, y = rnd.randrange(3, 237), rnd.randrange(84, LIP - 1)
        if NAME.get(at(im, x, y), 'g')[0] == 'g':
            c = rnd.choice(('g3', 'g4', 'b3', 'g1')); put(im, x, y, c); put(im, x, y - 1, 'b4' if c == 'b3' else c)
        else: put(im, x, y, 'k6'); put(im, x + 1, y, 'k2')
    for x in range(1, 239):
        green = noise(x, LIP) < share; m = 2 + int(abs(math.sin(x * .9) + math.sin(x * .37)) * (1.8 if green else .7))
        for k in range(m): put(im, x, LIP + k, ('g3' if k < 1 else 'g2' if k < m - 1 else 'g1') if green else ('k6' if k < 1 else 'k4'))
        put(im, x, LIP + m, 'p0'); put(im, x, LIP - 1, 'g4' if green else 'k6')
    if l >= 3:
        for _ in range(40 if l == 3 else 110):
            x, y = rnd.randrange(4, 236), rnd.randrange(86, LIP - 1); a, b = rnd.choice((('p5', 'o5'), ('p4', 'p5'), ('b5', 'k9'), ('b4', 'b5')))
            rows(im, x - 1, y - 1, '.a.\naba\n.a.', {'a': a, 'b': b}) if rnd.random() < .5 else put(im, x, y, a)
    return im

def pools(l):
    """water, 0-4: puddles by the rocks, then a sea, then it falls over the edge"""
    im = new(W, H)
    if l == 0: return im
    for x0, rx in ((112, 14), (62, 12), (166, 15))[:l + 1] if l < 3 else ((116, 70),):
        for x in range(x0 - rx, x0 + rx + 1):
            t = math.sqrt(max(0, 1 - ((x - x0) / rx) ** 2)); a = 3.4 if l >= 3 else 2.2
            for y in range(round(85.5 - a * t), round(85.5 + a * t) + 1): put(im, x, y, 'b2' if y < 85 else 'b3' if (x * 5 + y * 3) % 11 else 'b5')
    if l >= 3:
        for x0, w in ((3, 5), (233, 4)) if l == 4 else ((3, 4),):
            for x in range(x0, x0 + w):
                for y in range(120, 146): put(im, x, y, 'b3' if (x + y // 3) % 3 else 'b4')
                for y in range(146, 172): put(im, x, y, ('b4', 'b3', 'b5', 'b3')[(x * 3 + y // 4) % 4])
            for k in range(-1, w + 1): put(im, x0 + k, 171, 'b5'); put(im, x0 + k, 172, 'b4')
    return im

def flora(l):
    """what lives behind the fields, 0-4"""
    im = new(W, H); rnd = random.Random(5)
    def shroom(x, y, h, r, ramp):
        for k in range(h): put(im, x, y - k, 'k8'); put(im, x + 1, y - k, 'k6')
        ball(im, x + .5, y - h, r, r * .55, ramp); 
        for i in range(-r + 1, r + 1): put(im, x + i, round(y - h + r * .5) + 1, 'p1')
        for i, j in ((-r // 2, -1), (r // 3, -2), (r // 2 + 1, 0)): put(im, x + i, y - h + j, 'k9')
    def frond(x, y, h, c):
        for k in range(h): put(im, x + round(math.sin(k * .25) * 1.5), y - k, 'b1')
        for a in (15, 45, 80, 110, 140, 165): leaf(im, x + round(math.sin(h * .25) * 1.5), y - h, a, h * .55, 1.5, c)
    if l >= 1: shroom(76, 87, 8, 4, 'p2 p3 p4 p5'); frond(140, 87, 9, 'b1 b2 b3')
    if l >= 2: frond(98, 87, 14, 'b1 b2 b4'); shroom(160, 87, 13, 6, 'r2 r3 r4 r5'); shroom(54, 88, 6, 3, 'p2 p3 p4 p5')
    if l >= 3: shroom(122, 87, 21, 9, 'p2 p3 p4 p5'); frond(62, 87, 18, 'g1 g2 g4'); frond(178, 87, 15, 'b1 b3 b4')
    if l >= 4:
        shroom(88, 88, 17, 7, 'b2 b3 b4 b5'); frond(148, 88, 24, 'g1 g3 g5'); shroom(107, 88, 7, 4, 'r3 r4 r5 o4')
        for x in range(48, 188, 9): clump(im, x, 87, 5, 3.4, 'g0 g1 g2 g3 g4', rnd, .6)
        for x in range(50, 186, 7): put(im, x, 85 + x % 3, rnd.choice(('p5', 'b5', 'o5')))
    return outline(im, 'p0', below=False) if l else im

# ------------------------------------------------------------ the rocket, the engine, the farm from far away

def rocket_part(top):
    """the scaffolding, and in it the rocket up to that row (ROCKET_TOPS in src/space.odin)"""
    im, whole = rocket(0), rocket(1)
    for y in range(top, 72):
        for x in range(28):
            p = at(whole, x, y)
            if p[3]: put(im, x, y, p)
    return im

def rocket(k):
    """28x72, standing on row 55. 0 ribs and scaffolding, 1 whole, 2-3 burning"""
    im = new(28, 72); cx = 13.5
    half = lambda y: 7.4 * math.sin(min((y - 2) / 24, 1) * math.pi / 2) if y < 38 else 7.4 - (y - 38) * .14
    if k == 0:
        for y in range(6, 50):
            h = half(y)
            for x in (round(cx - h), round(cx), round(cx + h)): put(im, x, y, 'k5' if x < 14 else 'k4')
            if y % 8 == 0: rect(im, round(cx - h), y, round(h * 2) + 1, 1, 'k6')
        for y in range(30, 50): 
            for x in range(round(cx - half(y)), round(cx) + 1): put(im, x, y, 'k7' if x < 10 else 'k6')
            if y % 5 == 0: put(im, 9, y, 'k4')
        for x in (1, 25): rect(im, x, 10, 2, 46, 'w4'); rect(im, x + 1, 10, 1, 46, 'w2')
        for y in (18, 32, 46): rect(im, 1, y, 26, 1, 'w4'); rect(im, 1, y + 1, 26, 1, 'w2')
        line(im, 2, 45, 25, 33, 'w3'); line(im, 2, 31, 25, 19, 'w3')
        return outline(im, 'o0')
    for s in (-1, 1):                                                                                   # fins
        for y in range(38, 56):
            for d in range(round((y - 38) * .34) + 1): put(im, round(cx + s * (half(min(y, 49)) + d)), y, 'r4' if s < 0 else 'r3')
    for y in range(2, 51):
        h = half(y)
        for x in range(round(cx - h), round(cx + h) + 1):
            u = (x - cx) / max(h, 1)
            c = ('r5' if u < -.2 else 'r4' if u < .5 else 'r3') if y < 14 else ('k9' if u < -.1 else 'k8' if u < .45 else 'k6')
            if y in (14, 40): c = 'k5'
            if 41 <= y <= 44: c = 'r5' if u < -.1 else 'r4'
            put(im, x, y, c)
    ball(im, 13, 23, 4.2, 4.2, 'k4 k5'); ball(im, 13, 23, 3, 3, 'b1 b2 b3 b4'); put(im, 12, 21, 'k9')
    rows(im, 10, 31, '.ppp.\np....\nppp.p\np....\n.ppp.', {'p': 'p3'})                                    # the sign of the crubel: somebody has been there before
    rect(im, 12, 48, 4, 8, 'r3'); rect(im, 12, 48, 1, 8, 'r4'); rect(im, 9, 51, 10, 2, 'k3')
    outline(im, 'o0')
    if k > 1:
        n = 14 if k == 2 else 11
        for y in range(n):
            w = 4 * (1 - y / n) + (y % 2 if k == 3 else 0)
            for x in range(round(cx - w), round(cx + w) + 1): put(im, x, 56 + y, 'k9' if abs(x - cx) < w * .3 and y < n * .5 else 'o5' if abs(x - cx) < w * .6 else 'r5' if y < n * .8 else 'r4')
    return im

def engine(t):
    """38x56, foot on row 54: a tower with a ring that turns"""
    im = new(38, 56)
    for y in range(24, 55):
        h = 5 + (y - 24) * .3
        for x in range(round(19 - h), round(19 + h) + 1): put(im, x, y, 'k7' if x < 19 - h * .4 else 'k6' if x < 19 + h * .3 else 'k4')
        if y in (31, 39, 47): rect(im, round(19 - h), y, round(h * 2) + 1, 1, 'k3')
    rect(im, 15, 46, 8, 9, 'k1'); rect(im, 16, 47, 6, 8, 'p2'); rect(im, 17, 48, 3, 6, 'p4')
    for y, c in ((34, 'b4'), (42, 'p5')): rect(im, 17, y, 2, 2, c); rect(im, 21, y, 2, 2, c)
    ball(im, 19, 14, 6.5, 6.5, 'b1 b2 b3 b4 b5'); put(im, 16, 10, 'k9'); put(im, 17, 10, 'k9')
    rect(im, 17, 20, 5, 5, 'k5')
    for i in range(120):
        a = i / 120 * math.tau; x, y = 19 + math.cos(a) * 16, 14 + math.sin(a) * 4.5
        if math.sin(a) < 0 and abs(x - 19) < 7: continue
        lit = (i // 10 + t) % 4 == 0; put(im, x, y, 'o5' if lit else 'k7'); put(im, x, y + 1, 'o3' if lit else 'k5')
    return outline(im, 'p0')

def earth():
    im = new(22, 22); ball(im, 10.5, 10.5, 9, 9, 'b0 b1 b2 b3 b3 b4')
    rnd = random.Random(4)
    for x, y, rx, ry in ((7, 7, 3.6, 2.6), (9, 12, 2, 3.4), (15, 9, 2.4, 3)):
        for j in range(-4, 5):
            for i in range(-4, 5):
                if (i / rx) ** 2 + (j / ry) ** 2 < 1 + rnd.uniform(-.3, .2) and at(im, x + i, y + j)[3]: put(im, x + i, y + j, 'g3' if i + j < 0 else 'g2')
    for x, y, n in ((5, 4, 6), (11, 15, 6), (3, 12, 4)): line(im, x, y, x + n, y, 'k9')
    return im

# ------------------------------------------------------------ what stands on a tile

def tiles():
    """24x14: rubble a, rubble b, claimed, tilled, wet, crystal wild and claimed, ice wild and claimed"""
    def floor(seed):
        rnd = random.Random(seed); im = new(TW, TH)
        rect(im, 1, 1, 22, 12, 'k4'); rect(im, 1, 1, 22, 1, 'k6'); rect(im, 1, 1, 1, 12, 'k5'); rect(im, 1, 12, 22, 1, 'k2'); rect(im, 22, 2, 1, 11, 'k3')
        for x, y in ((3, 3), (20, 3), (3, 10), (20, 10)): put(im, x, y, 'k6'); put(im, x, y + 1, 'k3')
        for _ in range(7): put(im, rnd.randrange(4, 20), rnd.randrange(3, 11), 'k5')
        return im
    def rubble(seed, n):
        rnd = random.Random(seed); im = new(TW, TH)
        for _ in range(n):
            r = rnd.uniform(1, 2.8); ball(im, rnd.randrange(4, 20), rnd.randrange(4, 11), r, r * .7, 'k3 k4 k5 k6')
        return outline(im, 'k2')
    def till(wet):
        im = new(TW, TH); rect(im, 1, 1, 22, 12, 'p1')
        for y in range(1, 13):
            for x in range(1, 23):
                c = 'p0' if y % 4 == 0 else 'p1' if not wet else 'k0' if y % 4 == 1 else 'p0'
                if (x * 7 + y * 5) % 23 == 0: c = 'p2' if not wet else 'b1'
                put(im, x, y, c)
        return outline(im, 'p0')
    def crystal(im):
        for x, h, d in ((5, 6, -1), (8, 9, 0), (17, 7, 1), (14, 4, 0)):
            for k in range(h): put(im, x + d * k // 3, 11 - k, 'p5' if k > h * .6 else 'p4'); put(im, x + 1 + d * k // 3, 11 - k, 'p3')
            put(im, x + d * h // 3, 11 - h, 'k9')
        return outline(im, 'p0')
    def ice(im):
        for y in range(3, 12):
            for x in range(3, 21):
                if ((x - 12) / 8.6) ** 2 + ((y - 7) / 4.2) ** 2 < 1: put(im, x, y, 'b5' if (x + y * 2) % 9 < 2 else 'b4' if x + y < 19 else 'b3')
        return outline(im, 'b1')
    return [rubble(1, 3), rubble(6, 5), floor(2), till(0), till(1), crystal(new(TW, TH)), crystal(floor(3)), ice(new(TW, TH)), ice(floor(4))]

def buildings():
    """24x30, foot on row 27: bubble, mister, lamp, hive, mine, home, beacon"""
    out = []
    im = new(24, 30); rect(im, 5, 23, 14, 5, 'k5'); rect(im, 5, 23, 14, 1, 'k7'); rect(im, 5, 27, 14, 1, 'k3')                 # bubble: a leaf under glass
    for y in range(8, 24):
        for x in range(3, 21):
            d = math.hypot((x - 11.5) / 8.4, (y - 17) / 8.6)
            if d < 1: put(im, x, y, C['b5'][:3] + (90,) if d < .86 else 'b4')
    line(im, 11, 22, 11, 15, 'g2'); leaf(im, 11, 18, 150, 5, 1.6, 'g1 g3 g4'); leaf(im, 11, 16, 35, 5, 1.6, 'g2 g4 g5'); rect(im, 6, 12, 2, 3, 'k9'); put(im, 8, 11, 'k9'); out.append(outline(im, 'b1'))
    im = new(24, 30); rect(im, 9, 25, 6, 3, 'b2'); rect(im, 9, 25, 2, 3, 'b4'); rect(im, 14, 25, 1, 3, 'b1'); rect(im, 11, 18, 2, 7, 'k6'); rect(im, 12, 18, 1, 7, 'k4')   # mister: small, it stands between the tiles
    rect(im, 8, 17, 8, 1, 'k8'); rect(im, 8, 18, 1, 1, 'k5'); rect(im, 15, 18, 1, 1, 'k5'); ball(im, 11.5, 15, 1.6, 1.6, 'b3 b4 b5'); out.append(outline(im, 'b0'))
    im = new(24, 30); rect(im, 9, 25, 6, 3, 'k4'); rect(im, 11, 13, 2, 13, 'k6'); rect(im, 12, 13, 1, 13, 'k4')                                   # lamp
    ball(im, 11.5, 8.5, 5.4, 5.2, 'r5 o4 o5 o5'); ball(im, 10, 7, 2, 2, 'k9'); rect(im, 7, 13, 10, 1, 'k5'); rect(im, 9, 2, 6, 1, 'k5'); out.append(outline(im, 'r1'))
    im = new(24, 30)                                                                                                                             # hive
    for k, w in enumerate((3, 5, 6, 7, 7, 7, 6, 5)): rect(im, 12 - w, 11 + k * 2, w * 2, 2, 'o4' if k % 2 else 'o3'); rect(im, 12 - w, 11 + k * 2, 2, 2, 'o5'); rect(im, 12 + w - 2, 11 + k * 2, 2, 2, 'o2')
    ball(im, 11.5, 20, 2.4, 2.4, 'k1'); put(im, 11, 19, 'b5'); rect(im, 11, 7, 1, 4, 'k6'); put(im, 11, 6, 'r5'); rect(im, 8, 27, 8, 1, 'k4'); out.append(outline(im, 'o0'))
    im = new(24, 30); line(im, 5, 27, 11, 7, 'k6'); line(im, 18, 27, 12, 7, 'k5'); line(im, 6, 27, 11, 9, 'k7')                                       # mine
    for y in (13, 18, 23): line(im, 11 - (y - 7) // 3, y, 12 + (y - 7) // 3, y, 'k6'); line(im, 11 - (y - 7) // 3, y, 12 + (y - 2) // 3, y + 4, 'k4')
    rect(im, 11, 6, 2, 19, 'p4'); rect(im, 9, 4, 6, 3, 'k7'); rows(im, 10, 24, '.pp.\npPpp\npppp', {'p': 'p3', 'P': 'p5'}); out.append(outline(im, 'p0'))
    im = new(24, 30); ball(im, 11.5, 20, 9, 8.4, 'k4 k6 k7 k8 k9'); rect(im, 2, 24, 20, 6, (0, 0, 0, 0)); rect(im, 3, 24, 18, 4, 'k6'); rect(im, 3, 24, 18, 1, 'k8')   # home
    rect(im, 10, 20, 5, 8, 'p2'); rect(im, 11, 21, 3, 7, 'p4'); ball(im, 6, 19, 1.6, 1.6, 'o4 o5'); ball(im, 18, 19, 1.6, 1.6, 'o3 o4'); rect(im, 15, 8, 1, 5, 'k6'); put(im, 15, 7, 'r5'); out.append(outline(im, 'p0'))
    im = new(24, 30); rect(im, 7, 25, 10, 3, 'k5'); rect(im, 7, 25, 10, 1, 'k7')                                                                   # beacon
    for y in range(9, 25): rect(im, 10 - (y - 9) // 9, y, 4 + (y - 9) // 9 * 2, 1, 'p3' if (y // 3) % 2 else 'k8')
    for r, c in ((7, 'p4'), (4, 'p5')):
        for a in range(200, 341, 5): put(im, round(11.5 + math.cos(math.radians(a)) * r), round(9 + math.sin(math.radians(a)) * r), c)
    ball(im, 11.5, 7.5, 1.8, 1.8, 'p4 p5 k9'); out.append(outline(im, 'p0'))
    return out

def settler():
    """10x13, two steps in two suits"""
    out = []
    for a, b in (('k9', 'r5'), ('b5', 'o4')):
        for t in (0, 1):
            im = new(10, 13); ball(im, 4.5, 3.5, 2.8, 2.6, a); rect(im, 4, 3, 3, 2, 'p1'); put(im, 6, 3, 'b5'); rect(im, 3, 6, 4, 4, a); rect(im, 3, 7, 4, 1, b); rect(im, 1, 6, 2, 3, 'k6')
            rect(im, 3 - t, 10, 1, 2, 'k7'); rect(im, 6 + t - (1 if t else 0), 10, 1, 2 - t, 'k7'); out.append(outline(im, 'p0'))
    return out

def critter():
    """14x12: something round with three eyes, hopping; and something long"""
    out = []
    for t in (0, 1):
        im = new(14, 12); ball(im, 6.5, 7 - t, 4.6, 3.6 + t * .3, 'b1 b2 b3 b4'); 
        for x in (5, 7, 9): put(im, x, 5 - t, 'k9'); put(im, x, 6 - t, 'k0')
        line(im, 5, 3 - t, 4, 1 - t, 'b3'); put(im, 4, 1, 'p5'); line(im, 9, 3 - t, 10, 1, 'b3'); put(im, 10, 1, 'p5'); put(im, 4, 10, 'b1'); put(im, 9, 10, 'b1'); out.append(outline(im, 'b0'))
    for t in (0, 1):
        im = new(14, 12)
        for i, x in enumerate((2, 4, 6, 8)): ball(im, x, 8 - (i + t) % 2, 1.8, 1.8, 'p2 p3 p4')
        ball(im, 10, 6, 2.4, 2.4, 'p3 p4 p5'); put(im, 11, 5, 'k9'); put(im, 11, 6, 'k0'); line(im, 10, 3, 11, 1, 'p4'); put(im, 11, 1, 'o5'); out.append(outline(im, 'p0'))
    return out

# ------------------------------------------------------------ what grows: 24x30, on row 27

B = 27
def bud(im, x, y, c): line(im, x, y, x, y - 2, 'b2'); put(im, x - 1, y - 3, c); put(im, x + 1, y - 3, c); put(im, x, y - 4, 'k9' if c == 'b5' else 'b4')
def moonmoss(im, a):
    for i, (x, y) in enumerate(((6, B), (17, B - 1), (12, B - 5))):
        if a == 0: bud(im, x, y, 'b4'); continue
        r = (0, 2, 3, 4, 4.6)[a]; ball(im, x, y - r * .5, r, r * .62, 'b2 b3 b4' if a < 4 else 'b2 b3 b4 b5')
        if a >= 3:
            for k in (-2, 0, 2): line(im, x + k, y - r, x + k, y - r - 2, 'b3'); put(im, x + k, y - r - 3, 'k9' if a == 4 else 'b4')
def glowcap(im, a):
    for x, y, d in ((7, B, 0), (17, B - 1, -2), (12, B - 5, 2)):
        if a == 0: bud(im, x, y, 'p5'); continue
        h = (0, 3, 5, 8, 9)[a] + d // 2; r = (0, 1.6, 2.2, 3, 3.8)[a]
        rect(im, x, y - h, 2, h + 1, 'k7'); rect(im, x + 1, y - h, 1, h + 1, 'k5'); ball(im, x + .5, y - h - 1, r, r * .7, 'p2 p3 p4 p5' if a < 4 else 'r5 o4 o5 k9')
        if a == 4: rect(im, x - 2, y - h + 2, 6, 1, 'o3')
def starbean(im, a):
    for x in (7, 17):
        if a == 0: bud(im, x, B - 1, 'g5'); continue
        h = (0, 6, 11, 16, 18)[a]
        for k in range(h): put(im, x + round(math.sin(k * .7) * 1.4), B - k, 'g1' if k % 3 else 'g2')
        for k in range(3, h, 4): leaf(im, x, B - k, 25 if k // 4 % 2 else 155, 4.5, 1.5, 'g1 g3 g4')
        if a >= 3:
            for i, j in ((-3, 5), (3, 9), (-3, 13)): rows(im, x + i - 2, B - j - 2, '..s..\n.sss.\nsswss\n.sss.\n.s.s.', {'s': 'o4' if a == 4 else 'g4', 'w': 'k9' if a == 4 else 'g5'})
def prism_wheat(im, a):
    for i, x in enumerate((4, 9, 14, 19)):
        y = B - (i % 2) * 3
        if a == 0: bud(im, x, y, 'b5'); continue
        h = (0, 6, 10, 14, 15)[a]; line(im, x, y, x, y - h, 'b3')
        leaf(im, x, y - 2, 60 if i % 2 else 120, h * .5, 1.2, 'b2 b3 b4')
        if a >= 3:
            ramp = ('p4', 'b4', 'o5', 'g5')[i] if a == 4 else 'b3'
            for k in range(7): w = 1 if k in (0, 6) else 2; rect(im, x - w + 1, y - h - k, w * 2 - 1, 1, ramp if k % 2 else 'k9' if a == 4 else 'b4')
def void_melon(im, a):
    if a == 0: bud(im, 12, B - 1, 'p4'); return
    for x, y in ((5, B - 1), (18, B - 1), (5, B - 7), (19, B - 8))[:a + 1]: line(im, 12, B - 2, x, y, 'p3'); leaf(im, x, y, 120 if x < 12 else 60, 3 + a * .6, 1.8, 'p2 p3 p4')
    if a >= 3:
        r = 5 if a == 3 else 8.4; ball(im, 11.5, B - r * .8, r, r * .82, 'p1 p2 p3 p4'); ball(im, 11.8, B - r * .8 + .3, r - 1, r * .82 - 1, 'k0 p0 p0 p1 p2')
        rnd = random.Random(2)
        for _ in range(5 if a == 3 else 18):
            ang, d = rnd.uniform(0, math.tau), rnd.uniform(0, r * .75); put(im, 11.5 + math.cos(ang) * d, B - r * .8 + math.sin(ang) * d * .8, rnd.choice(('k9', 'b5', 'p5', 'o5')))
def comet_pepper(im, a):
    for x, d in ((6, -4), (17, 0)):
        if a == 0: bud(im, x, B - 1, 'r5'); continue
        h = (0, 7, 12, 17, 18)[a] + d // 2; line(im, x, B, x, B - h, 'g0'); line(im, x + 1, B, x + 1, B - h, 'g1')
        for k in range(3, h, 4): leaf(im, x, B - k, 150 if k // 4 % 2 else 30, 5, 1.5, 'g1 g2 g4')
        if a >= 3:
            for i, j in ((-3, 6), (3, 10), (-2, 14)):
                for k in range(5): rect(im, x + i, B - j + k, 3 if k < 2 else 2 if k < 4 else 1, 1, ('k9', 'o5', 'o4', 'r5', 'r4')[k] if a == 4 else 'g3')
def nebula_rose(im, a):
    if a == 0: bud(im, 12, B - 1, 'p5'); return
    h = (0, 7, 12, 16, 16)[a]
    for k in range(h + 1): put(im, 12 + round(math.sin(k * .4) * 1.6), B - k, 'p3'); put(im, 13 + round(math.sin(k * .4) * 1.6), B - k, 'p2')
    for k in range(3, h, 4): leaf(im, 12, B - k, 155 if k // 4 % 2 else 25, 6, 1.8, 'b1 b2 b4')
    if a == 3: ball(im, 12, B - h - 1, 2.6, 3.4, 'p2 p3 p4')
    if a == 4:
        for k in range(150):
            ang = k * .19; r = 7.4 * k / 150; put(im, round(12 + math.cos(ang) * r), round(B - h - 1 + math.sin(ang) * r * .82), ('k9', 'o5', 'p5', 'p4', 'p3', 'b3', 'b4')[min(int(r), 6)])
        for x, y in ((3, 9), (21, 12)): ball(im, x, B - y, 2, 1.8, 'p3 p4 p5'); put(im, x, B - y, 'k9')
CROPS = [moonmoss, glowcap, starbean, prism_wheat, void_melon, comet_pepper, nebula_rose]
def ages(f):
    out = []
    for a in range(5): im = new(24, 30); f(im, a); out.append(outline(im, 'p0'))
    return out

def produce():
    """14x14"""
    out = []
    im = new(14, 14); ball(im, 6.5, 8, 4.6, 3.4, 'b1 b2 b3 b4'); [(line(im, x, 5, x, 3, 'b3'), put(im, x, 2, 'k9')) for x in (4, 7, 9)]; out.append(im)
    im = new(14, 14); rect(im, 6, 7, 3, 5, 'k7'); ball(im, 6.5, 5.5, 4.4, 3, 'r5 o4 o5 k9'); out.append(im)
    im = new(14, 14); rows(im, 2, 2, '....s....\n....s....\n...sss...\nssswwssss\n.ssswsss.\n..sssss..\n..sssss..\n.sss.sss.\n.s.....s.', {'s': 'o4', 'w': 'k9'}); out.append(im)
    im = new(14, 14); [rect(im, 7 - w, 1 + k, w * 2 - 1, 1, ('k9', 'p4', 'b4', 'o5', 'g5')[k % 5]) for k, w in enumerate((1, 2, 3, 3, 3, 3, 3, 2, 1))]; line(im, 6, 10, 6, 12, 'b2'); out.append(im)
    im = new(14, 14); ball(im, 6.5, 7, 5, 4.6, 'k0 p0 p1 p2'); [put(im, x, y, c) for x, y, c in ((4, 5, 'k9'), (8, 6, 'b5'), (6, 9, 'p5'), (9, 9, 'o5'), (5, 7, 'p4'))]; line(im, 6, 2, 8, 1, 'g3'); out.append(im)
    im = new(14, 14); [rect(im, 3 + k // 2, 3 + k, max(6 - k // 2 - k // 4, 1), 1, ('k9', 'o5', 'o5', 'o4', 'o4', 'r5', 'r5', 'r4', 'r4')[k]) for k in range(9)]; rect(im, 5, 1, 2, 2, 'g2'); out.append(im)
    im = new(14, 14)
    for k in range(110): r = 5 * k / 110; put(im, round(6.5 + math.cos(k * .22) * r), round(6.5 + math.sin(k * .22) * r), ('k9', 'o5', 'p5', 'p4', 'b4')[min(int(r), 4)])
    out.append(im)
    return [outline(i, 'p0') for i in out]

def cards():
    """18x16 for the rail: the seven buildings, then a hammer and a leaf"""
    out = []
    for b in buildings():
        im = new(18, 16); im.paste(b.crop((3, 6, 21, 22)), (0, 0)); out.append(im)
    out[1] = new(18, 16); out[1].paste(buildings()[1].crop((3, 13, 21, 29)), (0, 0))
    out[2] = new(18, 16); out[2].paste(buildings()[2].crop((3, 1, 21, 17)), (0, 0))
    im = new(18, 16); line(im, 9, 6, 9, 14, 'w4'); line(im, 10, 6, 10, 14, 'w2'); rect(im, 4, 2, 11, 5, 'k7'); rect(im, 4, 5, 11, 2, 'k5'); rect(im, 13, 3, 2, 3, 'k9'); out.append(outline(im, 'k0'))
    im = new(18, 16); leaf(im, 4, 13, 45, 13, 4, 'g1 g3 g4'); out.append(outline(im, 'g0'))
    return out

def icons():
    """20x20: air, water, soil, life"""
    out = []
    im = new(20, 20)
    for y, a, b in ((6, 3, 14), (10, 1, 17), (14, 5, 13)): line(im, a, y, b, y, 'b4'); line(im, a, y + 1, b, y + 1, 'b3'); put(im, b + 1, y - 1, 'b4'); put(im, b + 1, y - 2, 'b5'); put(im, b, y - 3, 'b5')
    out.append(outline(im, 'b0'))
    im = new(20, 20); ball(im, 9.5, 12, 5.4, 5, 'b2 b3 b4'); [rect(im, 10 - w, 3 + k, w * 2 - 1, 1, 'b4') for k, w in enumerate((1, 1, 2, 3, 4))]; rect(im, 6, 11, 2, 3, 'k9'); out.append(outline(im, 'b0'))
    im = new(20, 20); rect(im, 2, 11, 16, 6, 'p2'); rect(im, 2, 14, 16, 3, 'p1'); [put(im, x, 13, 'p4') for x in (4, 9, 14)]; line(im, 9, 11, 9, 5, 'g2'); leaf(im, 9, 8, 150, 6, 2, 'g1 g3 g4'); leaf(im, 9, 6, 35, 6, 2, 'g2 g4 g5'); out.append(outline(im, 'p0'))
    im = new(20, 20); rows(im, 3, 4, '..ppp..ppp...\n.pPPpppPppp..\npPPpppppppppd\npPpppppppppdd\npppppppppppdd\n.pppppppppdd.\n..pppppppdd..\n...pppppdd...\n....pppdd....\n.....pdd.....\n......d......', {'p': 'p4', 'P': 'p5', 'd': 'p3'}); out.append(outline(im, 'p0'))
    return out
