"""The city over the planet: its deck, five buildings, who stays there and what ships bring. Places must match src/city.odin."""
from kit import *
import world
W, H, LIP, DECK = world.W, world.H, world.LIP, 122

def deck(seed=31):
    rnd = random.Random(seed); im = new(W, H)
    x = 5                                                                                               # the city that goes on behind
    while x < 232:
        w = rnd.randrange(9, 19); mid = 1 - abs(x - 120) / 120; h = int(24 + mid * 26 + rnd.uniform(-9, 14)); top = 106 - h
        a, b = rnd.choice((('b0', 'p0'), ('p1', 'p0'), ('p0', 'k1')))
        rect(im, x, top, min(w, 235 - x), h + 2, a); rect(im, x + w - 3, top, min(3, max(235 - x - w + 3, 0)), h + 2, b); rect(im, x, top, min(w, 235 - x), 1, 'p2' if a == 'p1' else 'b1')
        for y in range(top + 3, 104, 3):
            for i in range(x + 2, min(x + w - 3, 234), 3):
                if rnd.random() < .42: put(im, i, y, rnd.choice(('o4', 'o5', 'p5', 'b4', 'b4')))
        kind = rnd.randrange(4)
        if kind == 0 and x + w < 234: line(im, x + w // 2, top - 8, x + w // 2, top, 'k4'); put(im, x + w // 2, top - 9, 'r5')
        if kind == 1 and x + w < 234: ball(im, x + w / 2 - .5, top, w / 2 - 1, 5, 'p1 p2 p3')
        if kind == 2 and x + w < 234: rect(im, x + 2, top - 3, w - 5, 3, a)
        x += w + rnd.randrange(-1, 3)
    for x in range(2, 238):                                                                              # the hull below
        low = 173 - (max(0, 11 - x) ** 2) * .13 - (max(0, x - 229) ** 2) * .13
        for y in range(LIP - 6, int(low) + 1):
            d = y - LIP; c = 'k4' if d < 3 else 'k3' if d < 14 else 'k2'
            if x % 29 == 0 or d in (13, 22): c = 'k1'
            if rnd.random() < .04: c = 'k2'
            put(im, x, y, c)
        put(im, x, int(low) + 1, 'k0')
    for x in range(10, 232, 29): put(im, x, 163, 'p5'); put(im, x + 1, 163, 'p4')
    for x in range(1, 239):                                                                              # plates, and lines of light
        for y in range(105, LIP + 1):
            seam = (y - 105) % 8 == 7 or (x + (y - 105) // 8 * 11) % 24 == 0
            put(im, x, y, 'k3' if seam else 'k5' if y < 124 else 'k4')
            if not seam and rnd.random() < .035: put(im, x, y, 'k6')
        put(im, x, 105, 'k7'); put(im, x, 124, 'p4' if x % 9 < 7 else 'p5'); put(im, x, 125, 'p2')
        put(im, x, LIP - 1, 'b4' if x % 13 < 9 else 'b5'); put(im, x, LIP, 'b2'); put(im, x, LIP + 1, 'k1')
    for x in range(8, 232, 16):
        if not 104 < x < 134: rect(im, x, 135, 7, 1, 'k6')
    for x in (22, 84, 152, 214):                                                                         # little trees in pots
        rect(im, x, 127, 5, 4, 'k6'); rect(im, x, 127, 5, 1, 'k7'); clump(im, x + 2, 123, 4, 4, 'b0 b1 b2 b3 b4', rnd)
    return im

def ghost(im):
    """what it could be: lines of light and nothing between them"""
    out = new(im.width, im.height)
    for y in range(im.height):
        for x in range(im.width):
            p = at(im, x, y)
            if not p[3]: continue
            edge = any(not at(im, x + i, y + j)[3] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            r = at(im, x + 1, y); step = r[3] and abs(sum(r[:3]) - sum(p[:3])) > 150
            put(out, x, y, C['b4'] if edge else C['b2'] if step and (x + y) % 2 else C['b0'][:3] + ((150 if y % 3 else 200),))
    return out

HX, HY = (9, 22, 35, 48), (42, 61)                                                                        # the windows: also in city_view.odin
def hotel():
    """64x100, foot on row 97; eight round windows, one for each room"""
    im = new(64, 100)
    for y in range(26, 98):
        inn = 0 if y > 34 else (34 - y) // 3
        for x in range(4 + inn, 60 - inn): u = (x - 4) / 56; put(im, x, y, 'p3' if u < .12 else 'p2' if u < .72 else 'p1')
        if y in (37, 56, 75): rect(im, 4, y, 56, 1, 'p5'); rect(im, 4, y + 1, 56, 1, 'p1')
    rect(im, 14, 20, 36, 7, 'k6'); rect(im, 14, 20, 36, 1, 'k9'); rect(im, 11, 18, 42, 2, 'k7'); rect(im, 11, 18, 42, 1, 'k9')      # the pad on the roof
    for x in range(13, 52, 6): put(im, x, 19, 'r5')
    for x in HX:
        for y in HY: ball(im, x + 3.5, y + 5, 5.4, 6, 'k5 k6 k7 k8'); ball(im, x + 3.5, y + 5, 4, 4.7, 'k1')
    rect(im, 10, 80, 44, 18, 'p0'); rect(im, 12, 82, 16, 14, 'o3'); rect(im, 36, 82, 16, 14, 'o3'); rect(im, 12, 82, 16, 3, 'o5'); rect(im, 36, 82, 16, 3, 'o5')
    rect(im, 27, 82, 10, 16, 'k2'); rect(im, 28, 84, 4, 14, 'b3'); rect(im, 33, 84, 3, 14, 'b2'); put(im, 31, 91, 'k9'); put(im, 33, 91, 'k9')
    rect(im, 8, 78, 48, 3, 'r5'); rect(im, 8, 78, 48, 1, 'o4')
    for x in range(8, 56, 6): rect(im, x, 81, 3, 2, 'r4')
    for x in (15, 20, 40, 46): rect(im, x, 90, 3, 6, 'w1'); put(im, x + 1, 89, 'p5')
    rect(im, 1, 96, 62, 2, 'k6')
    out = outline(im, 'p0')
    for x, h in ((58, 1),): pass
    rows(out, 23, 5, '....................\n.k................k.\n', {'k': 'k6'})
    rect(out, 20, 5, 25, 11, 'p0'); rows(out, 22, 7, 'y...............yyy..\ny..............y.....\ny.yy.yyyyyyy...y.....\nyyyyyyyyyyyyy..yy...y\nyyyyyyyyyyyyy...yyyy.\ny...........y........\ny...........y........', {'y': 'o5'})      # a bed and a moon
    rect(out, 24, 16, 2, 3, 'k5'); rect(out, 39, 16, 2, 3, 'k5')
    return out

def diner():
    """46x52, foot 49"""
    im = new(46, 52)
    rect(im, 4, 24, 38, 26, 'k7'); rect(im, 4, 24, 5, 26, 'k9'); rect(im, 36, 24, 6, 26, 'k5'); rect(im, 4, 42, 38, 2, 'r5'); rect(im, 4, 45, 38, 1, 'b4')
    rect(im, 8, 27, 21, 13, 'k1'); rect(im, 9, 28, 19, 11, 'o4'); rect(im, 9, 28, 19, 3, 'o5'); rect(im, 9, 36, 19, 3, 'r4')
    for x in (11, 17, 23): rect(im, x, 34, 3, 2, 'b3'); rect(im, x + 1, 36, 1, 3, 'k6')
    rect(im, 31, 29, 8, 21, 'k2'); rect(im, 32, 30, 6, 20, 'b3'); rect(im, 32, 30, 2, 20, 'b4'); put(im, 37, 41, 'k9')
    ball(im, 22.5, 21, 21, 5.5, 'r2 r3 r4 r5'); ball(im, 22.5, 16, 10, 6, 'b1 b2 b3 b4 b5')
    for x in (6, 14, 22, 30, 38): put(im, x, 22, 'o5'); put(im, x + 1, 22, 'o4')
    out = outline(im, 'p0'); rect(out, 17, 0, 12, 10, 'p0'); rows(out, 19, 1, '.p..p...\n..p..p..\n.p..p...\noooooooo\nbbbbbbbb\n.bbbbbb.\n..bbbb..', {'p': 'p5', 'o': 'o5', 'b': 'b4'}); return out

def docks():
    """46x82, foot 79; three arms for three ships"""
    im = new(46, 82)
    for y in range(8, 80):
        put(im, 18, y, 'k7'); put(im, 19, y, 'k6'); put(im, 27, y, 'k6'); put(im, 28, y, 'k4')
        if y % 8 < 2: rect(im, 18, y, 11, 1, 'k6')
        d = (y % 16) * 8 // 16; put(im, 19 + (d if y % 32 < 16 else 8 - d), y, 'k5')
    for y, s in ((26, 1), (46, -1), (66, 1)):
        x = 24 if s > 0 else 3; rect(im, x, y, 20, 3, 'k6'); rect(im, x, y, 20, 1, 'k8'); rect(im, x, y + 2, 20, 1, 'k4')
        for k in range(0, 20, 4): put(im, x + k, y + 1, 'o5')
    rect(im, 14, 6, 19, 6, 'k7'); rect(im, 15, 7, 17, 3, 'b4'); rect(im, 14, 11, 19, 1, 'k5'); rect(im, 23, 0, 1, 6, 'k6')
    rect(im, 12, 70, 23, 10, 'k5'); rect(im, 12, 70, 23, 1, 'k7'); rect(im, 20, 72, 7, 8, 'p1'); rect(im, 21, 73, 5, 7, 'p3')
    return outline(im, 'p0')

def museum():
    """46x62, foot 59"""
    im = new(46, 62)
    ball(im, 22.5, 20, 14, 13, 'b1 b2 b3 b4 b5'); rect(im, 2, 21, 42, 14, (0, 0, 0, 0)); ball(im, 22.5, 13, 3, 3, 'k9'); put(im, 22, 13, 'p1'); put(im, 23, 13, 'p1')
    rect(im, 5, 20, 36, 3, 'k8'); rect(im, 3, 23, 40, 4, 'k7'); rect(im, 3, 23, 40, 1, 'k9'); rect(im, 5, 27, 36, 26, 'k3')
    for x in (6, 14, 28, 36): rect(im, x, 27, 4, 26, 'k8'); rect(im, x + 3, 27, 1, 26, 'k5'); rect(im, x, 27, 1, 26, 'k9'); rect(im, x - 1, 27, 6, 1, 'k9'); rect(im, x - 1, 52, 6, 1, 'k7')
    rect(im, 19, 33, 8, 20, 'o1'); rect(im, 20, 34, 6, 19, 'o4'); rect(im, 20, 34, 6, 5, 'o5')
    for k, y in enumerate((53, 55, 57)): rect(im, 4 - k, y, 38 + k * 2, 2, ('k8', 'k7', 'k6')[k]); rect(im, 4 - k, y + 1, 38 + k * 2, 1, 'k5')
    rect(im, 4, 59, 38, 1, 'k4')
    return outline(im, 'p0')

def bazaar():
    """46x50, foot 47"""
    im = new(46, 50)
    for x in (5, 39): rect(im, x, 18, 2, 30, 'w4'); rect(im, x + 1, 18, 1, 30, 'w2')
    rect(im, 7, 24, 32, 24, 'p0')
    for i, (x, c) in enumerate(((9, 'r5'), (15, 'b4'), (21, 'g4'), (27, 'o5'), (33, 'p5'))): ball(im, x + 1.5, 33, 1.8, 2.4, c); put(im, x + 1, 32, 'k9')
    rect(im, 4, 37, 38, 11, 'w3'); rect(im, 4, 37, 38, 2, 'w5'); rect(im, 4, 43, 38, 1, 'w2')
    for x in range(4, 42, 7): rect(im, x, 39, 1, 9, 'w2')
    for y in range(4, 25):
        t = (y - 4) / 20; w = 3 + 18.5 * t ** 1.4
        for x in range(round(22.5 - w), round(22.5 + w) + 1):
            stripe = int(((x - 22.5) / w + 1) * 4.5) % 2; put(im, x, y, ('p4' if x < 24 else 'p3') if stripe else ('o5' if x < 24 else 'o4'))
    for x in range(2, 44, 6): ball(im, x + 2, 25, 2.2, 1.8, 'p4' if x % 12 < 6 else 'o4')
    rect(im, 22, 0, 1, 5, 'k6'); rows(im, 23, 0, 'rrr.\nrrrr\nrrr.', {'r': 'r5'})
    for x in (9, 35): put(im, x, 27, 'k6'); ball(im, x, 29, 1.6, 1.8, 'o4 o5')
    return outline(im, 'p0')

def lift():
    """24x54, foot on row 52: the foot not built yet, the foot and its cabin, the cabin up in the city"""
    a = new(24, 54); rect(a, 4, 48, 16, 5, 'k4'); rect(a, 4, 48, 16, 1, 'k6')
    for k in range(4): ball(a, 11.5, 45 - k * 2, 7 - k * .3, 1.6, 'k5 k6 k7'); rect(a, 5, 45 - k * 2, 13, 1, 'k3')
    line(a, 17, 38, 21, 32, 'k6'); put(a, 21, 31, 'k7')
    def cabin(y):
        im = new(24, 54); rect(im, 3, 48, 18, 5, 'k5'); rect(im, 3, 48, 18, 1, 'k8'); rect(im, 3, 52, 18, 1, 'k3')
        if y < 30: rect(im, 9, y, 6, 50 - y, 'k4')
        ball(im, 11.5, 38, 7, 10.5, 'p1 p2 p3 p4'); ball(im, 11, 35, 4.6, 5, 'b1 b3 b4 b5'); rect(im, 8, 44, 8, 1, 'o5'); rect(im, 10, 24, 4, 5, 'k6'); put(im, 9, 32, 'k9'); put(im, 9, 33, 'k9'); return outline(im, 'p0')
    return [outline(a, 'p0'), cabin(40), cabin(40)]

# ------------------------------------------------------------ who comes to stay

def aliens():
    """14x16, foot 14; of each kind: standing, blinking with a step, glad"""
    out = []
    def fin(im, y=5, eyes=((5, 0), (8, 0)), white='k9', dark='k0', f=0):
        for x, d in eyes:
            if f == 1: rect(im, x - 1, y + d + 1, 2, 1, dark)
            elif f == 2: put(im, x - 1, y + d + 1, dark); put(im, x, y + d, dark)
            else: rect(im, x - 1, y + d, 2, 2, white); put(im, x, y + d + 1, dark)
        return outline(im, 'p0')
    for f in range(3):                                                                                   # made of embers
        im = new(14, 16); ball(im, 6.5, 9, 4.4, 5, 'r3 r4 r5 o4'); 
        for x, h in ((3, 3), (6, 6 if f != 1 else 5), (9, 4), (7, 4)): line(im, x, 6, x + (f == 2), 6 - h, 'o4'); put(im, x, 6, 'o5')
        rect(im, 4, 13, 2, 2, 'r3'); rect(im, 8 + (f == 1), 13, 2, 2, 'r3'); rect(im, 6, 11, 2, 1, 'o5'); out.append(fin(im, 8, f=f))
    for f in range(3):                                                                                   # out of the sea, in a bowl
        im = new(14, 16); ball(im, 6.5, 6, 5.4, 5.4, 'b2 b3 b4 b5'); ball(im, 6.5, 7, 3.6, 3.6, 'g2 g3 g4'); put(im, 3, 3, 'k9'); put(im, 4, 2, 'k9')
        for i, x in enumerate((3, 5, 8, 10)): line(im, x, 11, x + ((i + f) % 2) * 2 - 1, 14, 'g3')
        out.append(fin(im, 6, f=f))
    for f in range(3):                                                                                   # a shadow with a hat
        im = new(14, 16); ball(im, 6.5, 10, 4.2, 5.2, 'k0 p0 p1 p1'); rect(im, 1, 5, 12, 1, 'p3'); rect(im, 3, 1, 7, 4, 'p2'); rect(im, 3, 4, 7, 1, 'r5'); put(im, 3 + f, 15, 'p0')
        out.append(fin(im, 8, white='o5', dark='o3' if f != 0 else 'k0', f=f))
    for f in range(3):                                                                                   # full of nothing, on a string
        im = new(14, 16); d = f == 1; ball(im, 6.5, 5 + d, 5, 4.6, 'p3 p4 p5 p5'); put(im, 4, 2 + d, 'k9'); put(im, 3, 3 + d, 'k9'); rect(im, 6, 10 + d, 2, 1, 'p3')
        for k in range(4): put(im, 6 + (k // 2 + f) % 2, 11 + d + k, 'k7')
        put(im, 2, 9, 'p4'); put(im, 11, 9 - (f == 2) * 2, 'p4'); out.append(fin(im, 5 + d, f=f))
    return out

def rooms():
    """25x23, as seen from the front: hot, wet, dark, no weight"""
    rnd = random.Random(8); out = []
    im = new(25, 23); rect(im, 0, 0, 25, 23, 'r1'); [put(im, rnd.randrange(25), rnd.randrange(15), 'r2') for _ in range(40)]; rect(im, 0, 19, 25, 4, 'r4')
    for x in range(25): put(im, x, 19 - (x * 7 % 3 == 0), 'o4'); put(im, x, 21, 'o5' if x * 5 % 7 < 3 else 'r5')
    rect(im, 18, 10, 6, 9, 'k3'); rect(im, 19, 12, 4, 6, 'o4'); rect(im, 20, 14, 2, 4, 'o5'); out.append(im)
    im = new(25, 23); rect(im, 0, 0, 25, 23, 'b1'); rect(im, 0, 5, 25, 18, 'b2'); [put(im, x, 5 - (x // 3 % 2), 'b4') for x in range(25)]; rect(im, 0, 20, 25, 3, 'w4')
    [line(im, x, 20, x + (x % 2), 20 - h, 'g3') for x, h in ((2, 7), (4, 5), (21, 9), (23, 6))]; [put(im, x, y, 'b5') for x, y in ((19, 8), (18, 12), (6, 9), (20, 14))]; out.append(im)
    im = new(25, 23); rect(im, 0, 0, 25, 23, 'p1'); [put(im, rnd.randrange(25), rnd.randrange(16), rnd.choice(('p2', 'p3', 'k5'))) for _ in range(16)]; rect(im, 0, 20, 25, 3, 'p0')
    rect(im, 17, 14, 7, 6, 'p2'); rect(im, 17, 14, 7, 1, 'p3'); put(im, 20, 12, 'o3'); put(im, 20, 13, 'k6'); out.append(im)
    im = new(25, 23); rect(im, 0, 0, 25, 23, 'k7'); [rect(im, x, y, 5, 5, 'k8') for x in range(1, 25, 6) for y in range(1, 23, 6)]
    rect(im, 17, 4, 6, 2, 'p4'); rect(im, 18, 6, 1, 3, 'k5'); rect(im, 21, 6, 1, 3, 'k5'); ball(im, 4, 16, 2, 2, 'o4 o5'); rect(im, 20, 15, 3, 3, 'b3'); out.append(im)
    return out

def ships():
    """18x12, nose to the right"""
    out = []
    for a, b, c in (('k9', 'k6', 'r5'), ('o5', 'o3', 'b4'), ('g5', 'g3', 'p5')):
        im = new(18, 12); ball(im, 9, 6, 6.6, 3, f'{b} {a}'); ball(im, 11, 4.6, 2.2, 1.8, 'b3 b5'); rect(im, 2, 2, 3, 8, c); rect(im, 5, 9, 5, 1, c); out.append(outline(im, 'p0'))
    return out
def trips():
    out = []
    im = new(12, 12); ball(im, 5, 6, 4, 3.4, 'k3 k5 k6 k7'); put(im, 4, 5, 'k3'); put(im, 6, 7, 'k3'); ball(im, 9.5, 2, 1, 1, 'k6'); out.append(outline(im, 'p0'))
    im = new(12, 12); [line(im, 4, 7 + d, 10, 1 + d, c) for d, c in ((-1, 'b3'), (0, 'b4'), (1, 'b3'))]; ball(im, 3.5, 7.5, 2.4, 2.4, 'b4 b5 k9'); out.append(outline(im, 'p0'))
    im = new(12, 12); ball(im, 5.5, 5.5, 3, 3, 'k0'); [put(im, round(5.5 + math.cos(a / 9) * 5), round(5.5 + math.sin(a / 9) * 2), 'o5' if a % 9 < 5 else 'p5') for a in range(57) if not (math.sin(a / 9) < 0 and abs(math.cos(a / 9)) < .5)]; out.append(outline(im, 'p2'))
    return out

def finds():
    """14x14, in the order of FINDS"""
    out = []
    def add(text, key, x=2, y=2): im = new(14, 14); rows(im, x, y, text, key); out.append(outline(im, 'p0'))
    im = new(14, 14); ball(im, 6, 8, 4.4, 3.4, 'k4 k5 k6 k7'); rect(im, 5, 8, 3, 2, 'k1'); rows(im, 9, 1, '.nn\n.n.\nnn.\nnn.', {'n': 'o5'}); out.append(outline(im, 'p0'))
    add('....b....\n...bb....\n...bBb...\n..bBBb.b.\n..bBWBbb.\n.bBWWBBb.\n.bBWWWBb.\n..bBWBb..\n...bbb...', {'b': 'b3', 'B': 'b4', 'W': 'k9'})
    add('.wwwwww..\nwWWwWWww.\nwWWWWWww.\nwWWWWww..\n.wWWWww..\n.wW.wW...\n.wW.ww...\n.w...w...', {'w': 'w5', 'W': 'k9'})
    add('.k.....k.\n..k.g.k..\n..gGgGg..\nkgGggGGgk\n.gGggGGg.\nkgggggggk\n.gGgGGgg.\nk.ggggg.k', {'k': 'k5', 'g': 'g3', 'G': 'b5'})
    add('k.k.k....\nk.k.k.k..\nkkkkk.k..\nkKKKKkk..\nkKKKKk...\n.kKKk....\n.rrrr....\n.kKKk....\n.kKKk....', {'k': 'k6', 'K': 'k8', 'r': 'r5'})
    im = new(14, 14); [put(im, round(6.5 + math.cos(k * .3) * 5.4 * (1 - k / 130)), round(6.5 + math.sin(k * .3) * 5 * (1 - k / 130)), ('o5', 'p5', 'p4', 'b4')[k // 8 % 4]) for k in range(80)]; ball(im, 6.5, 6.5, 2.4, 2.4, 'k0'); out.append(outline(im, 'p0'))
    add('wwwwwwwww\nwb..b..rw\nw...bb..w\nwbb...b.w\nw..bb...w\nwb...bb.w\nwwwwwwwww'.replace('.', 'd'), {'w': 'w5', 'd': 'b0', 'b': 'k9', 'r': 'r5'}, 2, 3)
    add('.rrr.....\n.rrr.....\n.rwr.....\n.rrwr....\n.rrrwrrr.\n.rrrrrrrr\nkkkkkkkkk\nk..kkkkk.', {'r': 'r4', 'w': 'k9', 'k': 'k3'})
    im = new(14, 14); [leaf(im, 6, 12, a, 9, 1.4, 'k6 k8 k9') for a in (60, 90, 120, 150, 30)]; out.append(outline(im, 'b1'))
    add('......n..\n.....nn..\n..wwwwwww\n.wWWWWWw.\nwwwwwww..\nwddodww..\nwddddww..\nwwwwww...', {'w': 'w4', 'W': 'o5', 'd': 'w2', 'o': 'o5', 'n': 'p5'})
    im = new(14, 14); ball(im, 6.5, 7, 4, 5, 'o2 o3 o4 o5'); put(im, 5, 4, 'k9'); put(im, 4, 5, 'k9'); line(im, 3, 8, 10, 8, 'o2'); out.append(outline(im, 'p0'))
    add('o...o...o\noo.ooo.oo\nokoooooko\noooopoooo\nooooooooo\nkkkkkkkkk\n.d..d.d..\nd..d....d', {'o': 'o5', 'k': 'o3', 'p': 'p5', 'd': 'k7'}, 2, 3)
    return out

def wares():
    """14x14: a jar of sun, a silver tongue, a cup and saucer, something wrapped"""
    out = []
    im = new(14, 14); rect(im, 4, 1, 6, 2, 'w4'); rect(im, 3, 4, 8, 9, 'b4'); ball(im, 6.5, 8, 2.6, 2.6, 'o4 o5 o5'); put(im, 4, 5, 'k9'); out.append(outline(im, 'p0'))
    im = new(14, 14); ball(im, 6.5, 4, 5, 3, 'r3 r4'); rect(im, 3, 3, 8, 1, 'k9'); rect(im, 4, 5, 6, 5, 'k7'); ball(im, 6.5, 10, 3, 2.4, 'k6 k8 k9'); line(im, 6, 5, 6, 10, 'k5'); out.append(outline(im, 'p0'))
    im = new(14, 14); rect(im, 3, 5, 7, 5, 'k9'); rect(im, 9, 5, 1, 5, 'k6'); rect(im, 10, 6, 2, 3, 'k8'); rect(im, 1, 11, 11, 1, 'k8'); rect(im, 4, 5, 5, 1, 'o2'); put(im, 5, 2, 'k7'); put(im, 6, 3, 'k7'); put(im, 8, 1, 'k7'); put(im, 7, 2, 'k7'); out.append(outline(im, 'p0'))
    im = new(14, 14); rect(im, 2, 4, 10, 9, 'w4'); rect(im, 2, 4, 10, 1, 'w5'); rect(im, 6, 4, 2, 9, 'p4'); rect(im, 2, 8, 10, 1, 'p4'); rows(im, 4, 1, 'pp.pp\n.ppp.\n..p..', {'p': 'p5'}); out.append(outline(im, 'p0'))
    return out
