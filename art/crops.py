"""The eight crops, five ages each: 24x36, standing on row 31. Also what is picked, as 12x12 icons."""
from kit import *
W, H, BASE = 24, 36, 31
LEAF, DEEP, PALE = 'g1 g2 g3', 'g0 g1 g2', 'g2 g3 g4'
SILVER = 'b1 b2 b4'

def sprout(im, x, y, s=0):
    line(im, x, y, x, y - 2 - s, 'g3')
    put(im, x - 1, y - 3 - s, 'g4'); put(im, x + 1, y - 3 - s, 'g3'); put(im, x - 2, y - 4 - s, 'g5'); put(im, x + 2, y - 4 - s, 'g4')

def radish(im, a):
    for x, y in ((12, BASE - 6), (6, BASE), (18, BASE)):
        if a == 0: sprout(im, x, y); continue
        n = (0, 5, 7, 9, 9)[a]
        if a >= 3: ball(im, x, y - 1, 2.6 if a == 3 else 3.4, 2.4 if a == 3 else 3, 'p2 p3 p4 p5')
        if a == 4: put(im, x - 1, y - 3, 'k9')
        for ang, l in ((150, .8), (30, .8), (115, 1), (65, 1)): leaf(im, x, y - (3 if a >= 3 else 0), ang, n * l * .75, 1.2 + a * .15, LEAF if a < 3 else PALE)

def carrot(im, a):
    for x, y in ((12, BASE - 6), (6, BASE), (18, BASE)):
        if a == 0: sprout(im, x, y); continue
        n = (0, 5, 8, 11, 12)[a]
        if a >= 3:
            rect(im, x - 2, y - 2, 5, 3, 'r5'); rect(im, x - 2, y - 2, 2, 2, 'o4'); rect(im, x + 2, y - 2, 1, 3, 'r4')
            if a == 4: rect(im, x - 1, y + 1, 3, 1, 'r5'); put(im, x + 1, y + 1, 'r4'); put(im, x - 2, y - 2, 'o5'); put(im, x, y - 1, 'r4')
        top = y - (3 if a >= 3 else 0)
        for ang, l in ((130, .8), (50, .8), (105, 1), (80, .95)):
            r = math.radians(ang)
            for k in range(1, int(n * l) + 1):
                px, py = x + math.cos(r) * k, top - math.sin(r) * k
                put(im, round(px), round(py), 'g2')
                if k > 2 and k % 2 == 0:
                    put(im, round(px) - 1, round(py), 'g3'); put(im, round(px) + 1, round(py) - 1, 'g4' if a > 2 else 'g3')

def tomato(im, a):
    for x in ((12,) if a == 0 else (7, 17)):
        if a == 0: sprout(im, 7, BASE - 1); sprout(im, 17, BASE - 1); continue
        n = (0, 7, 13, 18, 19)[a]
        if a >= 2: line(im, x + 1, BASE, x + 1, BASE - n - 2, 'w3'); put(im, x + 1, BASE - n - 2, 'w5')
        line(im, x, BASE, x, BASE - n + 1, 'g1')
        for k in range(2, n, 3):
            s = 1 if k % 2 else -1
            leaf(im, x, BASE - k, 90 + s * 62, 4.6, 1.6, LEAF); leaf(im, x, BASE - k - 1, 90 - s * 55, 4.2, 1.5, PALE if k > n * .6 else LEAF)
        spots = ((-3, 5), (3, 8), (-3, 12), (2, 15))
        if a == 3:
            for i, j in spots: ball(im, x + i, BASE - j, 1.2, 1.2, 'g2 g4 g5')
        if a == 4:
            for i, j in spots: ball(im, x + i, BASE - j, 1.9, 1.9, 'r2 r3 r4'); put(im, x + i - 1, BASE - j - 1, 'r5'); put(im, x + i, BASE - j - 2, 'g3')

def corn(im, a):
    for x, y, d in ((12, BASE - 4, -1), (6, BASE, 0), (18, BASE, 0)):
        if a == 0: sprout(im, x, y, 1); continue
        n = (0, 9, 16, 22, 24)[a] + d
        rect(im, x, y - n, 2, n + 1, 'g2'); line(im, x + 1, y, x + 1, y - n, 'g1')
        for k in range(3, n - 1, 4):
            s = 1 if (k // 4) % 2 else -1
            leaf(im, x + (s > 0), y - k, 90 - s * 48, 6.5 if a > 1 else 4.5, 1.1, LEAF if k < n * .5 else PALE)
        if a >= 3:
            for i in (-2, 0, 2): line(im, x, y - n, x + i, y - n - 3, 'o4' if a == 4 else 'g4')
        if a == 4:
            s = -1 if x < 12 else 1
            rows(im, x + (1 if s > 0 else -3), y - 15, '.Y.\nYyo\nYyo\nYyo\nGyo\nGGo\n.G.', {'Y': 'o5', 'y': 'o4', 'o': 'o3', 'G': 'g4'})

def strawberry(im, a):
    if a == 0: sprout(im, 6, BASE); sprout(im, 17, BASE - 1); sprout(im, 12, BASE - 6); return
    rnd = random.Random(a + 4)
    r = (0, 4, 6.5, 9, 9.5)[a]
    if a == 1:
        for x, y in ((6, BASE - 2), (17, BASE - 3), (12, BASE - 7)):
            for ang in (20, 90, 160): leaf(im, x, y + 2, ang, 4, 1.7, LEAF)
        return
    clump(im, 12, BASE - r * .55, r + 1, r * .62, 'g0 g1 g2 g3', rnd, .5)
    for i, ang in enumerate((168, 140, 112, 78, 50, 18, -8, 188)): leaf(im, 12, BASE - r * .45, ang, r + .5, 2.2, PALE if i % 3 == 0 else LEAF)
    if a == 3:
        for x, y in ((5, 5), (13, 9), (18, 4), (9, 1)): rows(im, x, BASE - y - 1, '.w.\nwyw\n.w.', {'w': 'k9', 'y': 'o4'})
    if a == 4:
        for x, y in ((3, 6), (10, 3), (17, 5), (12, 10), (6, 11)): rows(im, x, BASE - y - 1, 'gGg\nrRr\nrrd\n.d.', {'g': 'g3', 'G': 'g5', 'R': 'r5', 'r': 'r4', 'd': 'r3'}); put(im, x + 1, BASE - y + 1, 'o5')

def pumpkin(im, a):
    if a == 0: sprout(im, 12, BASE - 2, 1); return
    rnd = random.Random(9)
    vines = [(6, BASE - 2), (18, BASE - 1), (4, BASE - 8), (19, BASE - 9), (12, BASE - 11)][:a + 1]
    for x, y in vines: line(im, 12, BASE - 3, x, y, 'g1')
    for i, (x, y) in enumerate(vines):
        clump(im, x, y, 2.6 + a * .45, 2 + a * .3, 'g1 g2 g3 g4', rnd, .7)
    if a == 3:
        ball(im, 12, BASE - 4, 5, 4, 'g1 g2 g3 g4')
        for i in (-3, 0, 3): line(im, 12 + i, BASE - 6, 12 + i, BASE - 2, 'g2')
        rows(im, 3, BASE - 13, '.yy.\nyoyy\n.yy.', {'y': 'o4', 'o': 'r5'})
    if a == 4:
        ball(im, 12, BASE - 6, 9.5, 7, 'r3 r4 r5 o4 o5')
        for i, h in ((-6, 4), (-2, 6), (3, 6), (7, 3)): line(im, 12 + i, BASE - 6 - h + 1, 12 + i, BASE - 6 + h - 1, 'r4' if i < 0 else 'r3')
        rect(im, 11, BASE - 16, 3, 4, 'g1'); rect(im, 11, BASE - 16, 1, 3, 'g3'); put(im, 14, BASE - 16, 'g2')
        leaf(im, 14, BASE - 12, 15, 6, 2, PALE); leaf(im, 9, BASE - 12, 170, 6, 2, LEAF)

def flower(im, cx, cy, petals, heart, r):
    for k in range(12):
        a = k / 12 * math.tau
        for d in range(2, r + 1):
            put(im, round(cx + math.cos(a) * d), round(cy + math.sin(a) * d * .95), petals[0] if math.sin(a) > .4 else petals[2] if math.sin(a) < -.3 and d > 2 else petals[1])
    ball(im, cx, cy, r * .5, r * .48, heart)

def sunflower(im, a):
    for x, y, d in ((7, BASE - 3, 0), (17, BASE, -5)):
        if a == 0: sprout(im, x, y, 1); continue
        n = (0, 8, 14, 20, 21)[a] + d * min(a, 3) // 3
        rect(im, x, y - n, 2, n + 1, 'g2'); line(im, x + 1, y, x + 1, y - n, 'g1')
        for k in range(3, n - 3, 5): leaf(im, x, y - k, 155, 5.5, 2, LEAF); leaf(im, x + 1, y - k - 2, 25, 5.5, 2, PALE)
        if a == 3: ball(im, x + .5, y - n, 3, 3, 'g1 g2 g3 g4'); rect(im, x, y - n - 3, 2, 1, 'o4')
        if a == 4: flower(im, x, y - n, ('o3', 'o4', 'o5'), 'o0 o1 o2', 6)

def moonflower(im, a):
    if a == 0: sprout(im, 12, BASE - 1, 1); put(im, 10, BASE - 6, 'b5'); return
    n = (0, 8, 14, 19, 20)[a]
    for k in range(n + 1):
        x = 12 + round(math.sin(k * .42) * 2.4)
        put(im, x, BASE - k, 'b1'); put(im, x + 1, BASE - k, 'b2')
        if k % 4 == 2: leaf(im, x, BASE - k, 160 if k % 8 == 2 else 20, 6, 2, SILVER)
    tip = 12 + round(math.sin(n * .42) * 2.4)
    if a == 3:
        ball(im, tip, BASE - n, 2, 3.4, 'p2 p3 p4 p5'); ball(im, 6, BASE - 12, 1.5, 2.5, 'p2 p3 p4')
    if a == 4:
        flower(im, tip, BASE - n - 1, ('p4', 'b5', 'k9'), 'o4 o5 k9', 7)
        flower(im, 5, BASE - 12, ('p3', 'p5', 'b5'), 'o4 o5', 4); flower(im, 19, BASE - 9, ('p3', 'p5', 'b5'), 'o4 o5', 4)

CROPS = [radish, carrot, tomato, corn, strawberry, pumpkin, sunflower, moonflower]

def sheet(f):
    out = []
    for a in range(5):
        im = new(W, H); f(im, a); out.append(outline(im))
    return strip(out)

def icons():
    out = []
    for i in range(8):
        im = new(14, 14)
        if i == 0:
            leaf(im, 6, 5, 125, 5, 1.6, PALE); leaf(im, 7, 5, 60, 5, 1.6, LEAF); ball(im, 6.5, 8, 3.4, 3, 'p2 p3 p4 p5'); put(im, 5, 6, 'k9'); put(im, 7, 12, 'p4')
        if i == 1:
            for d in (110, 85, 55): leaf(im, 9, 4, d, 4, .9, PALE)
            rows(im, 3, 4, '....ooO\n...oooo\n..Ooood\n.oooodd\n.ooood.\nooodd..\nood....\nd......', {'o': 'r5', 'O': 'o4', 'd': 'r4'})
        if i == 2: ball(im, 6.5, 7.5, 4.6, 4.2, 'r2 r3 r4 r5'); put(im, 4, 5, 'o5'); rows(im, 4, 2, '..g..\ngGgGg\n.g.g.', {'g': 'g2', 'G': 'g4'})
        if i == 3: rows(im, 3, 1, '...yy..\n..YyYo.\n..yYyo.\n..YyYo.\ngGyYyoG\n.gGyogG\n.ggGggg\n..ggg..\n...g...', {'y': 'o4', 'Y': 'o5', 'o': 'o3', 'g': 'g2', 'G': 'g4'})
        if i == 4: rows(im, 3, 2, '..ggg..\n.gGgGg.\nrrRgrrd\nrRrrYrd\nrrYrrrd\n.rrrrd.\n..rYd..\n...d...', {'g': 'g2', 'G': 'g4', 'r': 'r4', 'R': 'r5', 'd': 'r3', 'Y': 'o5'})
        if i == 5:
            ball(im, 6.5, 8, 5.4, 4.2, 'r3 r4 r5 o4')
            for x, h in ((4, 3), (7, 4), (10, 2)): line(im, x, 8 - h + 1, x, 8 + h, 'r4')
            rect(im, 6, 2, 2, 3, 'g2')
        if i == 6: flower(im, 6, 6, ('o3', 'o4', 'o5'), 'o0 o1 o2', 5)
        if i == 7: flower(im, 6, 6, ('p4', 'b5', 'k9'), 'o4 o5 k9', 5)
        out.append(outline(im))
    return strip(out)
