"""The town: street, businesses, the car, people. The picture is 240x176; places must match src/town.odin.
A building is 48x78, its feet on row 74. Frames: 0 for sale, 1 yours, 2 grown, 3 4 the lit windows of 1 and 2, 5 6 7 snow on 0 1 2."""
from kit import *
import world
from world import W, H, LIP, top_edge
BW, BH, FOOT = 48, 78, 74
STREET = 122

def street():
    rnd = random.Random(9)
    im = new(W, H)
    for x in range(2, 238):                              # the earth's face, with the town's pipes in it
        low = 175 - (max(0, 8 - x) ** 2) * .12 - (max(0, x - 232) ** 2) * .12
        for y in range(LIP - 6, int(low) + 1):
            d = y - LIP + math.sin(x * .11) * 1.2
            c = 'k3' if d < 5 else 'w0' if d < 17 else 'o0'
            if rnd.random() < .07: c = {'k3': 'k2', 'w0': 'o0', 'o0': 'r0'}[c]
            if rnd.random() < .03 and d < 20: c = {'k3': 'k4', 'w0': 'w1'}.get(c, c)
            if x in (2, 3, 236, 237): c = 'o0'
            put(im, x, y, c)
    for x in range(4, 236):                              # one pipe along, joints
        for k, c in enumerate(('k6', 'k5', 'k4', 'k2')): put(im, x, 171 + k, c)
    for x in range(14, 236, 31): rect(im, x, 170, 3, 6, 'k5'); rect(im, x, 170, 1, 6, 'k7'); rect(im, x + 2, 170, 1, 6, 'k3')
    for x in range(1, 239):                              # grass behind, and cobbles before the doors
        for y in range(int(top_edge(x)) + 6, LIP + 1):
            v = math.sin(x * .07 + y * .11) + math.sin(x * .031 - y * .17 + 2) + rnd.uniform(-.5, .5)
            put(im, x, y, 'g2' if v > .7 else 'g1' if v > -1.2 else 'g0')
    for x in range(1, 239):
        for y in range(106, 128):
            row = (y - 106) // 3
            seam = (y - 106) % 3 == 2 or (x + row * 3) % 6 == 0
            v = rnd.random()
            put(im, x, y, 'k4' if seam else 'k6' if v < .82 else 'k7' if v < .93 else 'k5')
    for x in range(1, 239):                              # kerb and road
        put(im, x, 127, 'k8' if x % 13 else 'k6'); put(im, x, 128, 'k5'); put(im, x, 129, 'k2')
        for y in range(130, LIP): put(im, x, y, 'k3' if rnd.random() < .93 else rnd.choice(('k2', 'k4')))
        if x % 16 < 9: put(im, x, 137, 'o5'); put(im, x, 138, 'o4')
        put(im, x, LIP - 1, 'k7' if x % 13 else 'k5'); put(im, x, LIP, 'k6'); put(im, x, LIP + 1, 'k4'); put(im, x, LIP + 2, 'k1')
    for x in (52, 171): ball(im, x, 134, 3.4, 1.4, 'k1 k2 k4 k5')   # covers
    for x in range(3, 237):                              # weeds along the back and in the cracks
        if rnd.random() < .5: line(im, x, 107, x, 107 - rnd.randrange(1, 5), rnd.choice(('g1', 'g2', 'g3')))
        if rnd.random() < .04: put(im, x, 126, 'g3'); put(im, x, 125, 'g4')
    for x, r in ((6, 6), (232, 7)):                      # bushes at both ends
        clump(im, x, 101, r + 2, r, 'g0 g1 g2 g3 g4', rnd)
    return im

def lamp(im, x, y):
    rect(im, x, y - 26, 1, 26, 'k3'); rect(im, x + 1, y - 26, 1, 26, 'k5'); rect(im, x - 1, y - 1, 4, 2, 'k2')
    rect(im, x - 1, y - 31, 4, 5, 'k2'); rect(im, x, y - 30, 2, 3, 'o5'); rect(im, x, y - 32, 2, 1, 'k3')

def wall(im, x, y, w, h, hi, mid, lo, seam, brick=True):
    for j in range(h):
        for i in range(w):
            row = j // 3
            s = brick and (j % 3 == 2 or (i + (row % 2) * 3) % 6 == 0)
            c = seam if s else hi if i < 2 else lo if i > w - 4 else mid
            put(im, x + i, y + j, c)

class Panes:
    """Windows remember where they are, so that they can be lit."""
    def __init__(self): self.at = []
    def add(self, im, x, y, w, h, frame='w1', state=1, bars=True):
        rect(im, x - 1, y - 1, w + 2, h + 2, frame)
        if state == 0:                                   # planks over it
            rect(im, x, y, w, h, 'k1')
            for k in range(0, h, 3): rect(im, x - 1, y + k, w + 2, 2, 'w3'); rect(im, x - 1, y + k + 1, w + 2, 1, 'w2')
            return
        rect(im, x, y, w, h, 'b1'); rect(im, x, y, w, max(h // 3, 1), 'b2')
        for k in range(min(w, h) // 2): put(im, x + 1 + k, y + h // 2 - k, 'b4')
        if bars and w > 5: rect(im, x + w // 2, y, 1, h, frame)
        rect(im, x - 1, y + h + 1, w + 2, 1, 'k7')
        self.at.append((x, y, w, h, bars and w > 5))
    def lit(self):
        im = new(BW, BH)
        for x, y, w, h, bar in self.at:
            rect(im, x, y, w, h, 'o5'); rect(im, x, y, w, max(h // 3, 1), 'w5'); rect(im, x, y + h - 1, w, 1, 'o4')
            if bar: rect(im, x + w // 2, y, 1, h, 'o2')
        return im

def door(im, x, y, w, h, a, b, state):
    rect(im, x - 1, y - 1, w + 2, h + 1, 'o0'); rect(im, x, y, w, h, a); rect(im, x, y, 1, h, b)
    if state == 0: line(im, x - 1, y + 2, x + w, y + h - 3, 'w4'); line(im, x - 1, y + 3, x + w, y + h - 2, 'w2'); line(im, x + w, y + 2, x - 1, y + h - 3, 'w4')
    else: put(im, x + w - 2, y + h // 2, 'o5')

def awning(im, x, y, w, a, b, h=5):
    for i in range(w):
        s = (i // 4) % 2
        for j in range(h): put(im, x + i, y + j, ((a, b)[s] if j < h - 2 else (DARKER.get(a, a), 'k7')[s]))
        if i % 4 in (1, 2): put(im, x + i, y + h, (DARKER.get(a, a), 'k7')[s])

def sale(im, x, y):
    rect(im, x, y, 13, 8, 'o0'); rect(im, x + 1, y + 1, 11, 6, 'w5')
    rows(im, x + 4, y + 2, '.oo..\nohoo.\nooor.\n.or..', {'o': 'o4', 'h': 'o5', 'r': 'o2'}); rect(im, x + 6, y + 8, 1, 6, 'w2')

def bakery(s):
    im, p = new(BW, BH), Panes(); top = 38 if s < 2 else 30
    wall(im, 4, top, 38, FOOT - top + 1, 'w5', 'w5' if s else 'w4', 'w4' if s else 'w3', 'w4' if s else 'w3', False)
    for x in (4, 22, 41): rect(im, x, top, 2, FOOT - top, 'w1')                 # timber
    rect(im, 4, top + 13, 39, 2, 'w1')
    for y in range(12):                                                         # a thatch-steep roof
        for x in range(2 + y * -1 + 11, 44 + y - 9):
            if 1 <= x <= 45: put(im, x, top - 11 + y, ('r4' if s else 'k5') if (x + y * 2) % 5 else ('r2' if s else 'k3'))
    rect(im, 1, top, 44, 2, 'r2' if s else 'k2')
    rect(im, 32, top - 16, 6, 12, 'k5'); rect(im, 32, top - 16, 2, 12, 'k6'); rect(im, 31, top - 17, 8, 2, 'k7')
    for x in (9, 29): p.add(im, x, top + 4, 7, 6, 'w1', s)
    p.add(im, 8, FOOT - 15, 15, 9, 'w1', s, False)
    if s:
        for x, c in ((9, 'o3'), (13, 'o4'), (17, 'o3'), (20, 'o4')): ball(im, x + 1, FOOT - 8, 2, 1.4, f'{c} o5')
        awning(im, 5, FOOT - 21, 21, 'r4', 'k9')
        rows(im, 27, FOOT - 24, '.oooo.\noOoOoo\noooooo\n.oooo.', {'o': 'o4', 'O': 'o5'})      # a loaf for a sign
    door(im, 30, FOOT - 15, 9, 16, 'w2', 'w3', s)
    if s == 2:
        for x in (9, 29): rect(im, x - 1, top + 11, 9, 2, 'w3'); [put(im, x + k, top + 10, ('p5', 'g3', 'r4', 'g4')[k % 4]) for k in range(-1, 8)]
    if not s: sale(im, 26, FOOT - 12)
    return outline(im, 'o0'), p

def cannery(s):
    im, p = new(BW, BH), Panes(); top = 32
    a = ('r4', 'r3', 'r2', 'r1') if s else ('k5', 'k4', 'k3', 'k2')
    wall(im, 2, top, 44, FOOT - top + 1, *a)
    for k in range(3):                                                          # saw teeth
        x0 = 2 + k * 15
        for x in range(14):
            for y in range(int(x * .75) + 1): put(im, x0 + x, top - y, 'k5' if y > int(x * .75) - 2 else ('b2' if s else 'k3') if x > 10 else a[1])
    if s == 2:
        for x in (4, 12): rect(im, x, top - 22, 5, 24, 'k6'); rect(im, x, top - 22, 1, 24, 'k8'); rect(im, x + 4, top - 22, 1, 24, 'k4'); rect(im, x - 1, top - 22, 7, 2, 'r3')
    else: rect(im, 5, top - 17, 5, 18, 'k5'); rect(im, 5, top - 17, 1, 18, 'k7'); rect(im, 4, top - 17, 7, 2, 'k4')
    rect(im, 2, top + 1, 44, 2, 'k7' if s else 'k4')
    for x in (6, 17, 28, 37): p.add(im, x, top + 7, 6, 8, 'k4', s)
    if s:                                                                       # the tin
        rect(im, 20, FOOT - 23, 8, 0, 'k8')
        rect(im, 6, FOOT - 17, 8, 11, 'k7'); rect(im, 6, FOOT - 17, 2, 11, 'k9'); rect(im, 6, FOOT - 14, 8, 5, 'r4'); ball(im, 10, FOOT - 12, 1.6, 1.6, 'o4 o5'); rect(im, 6, FOOT - 18, 8, 1, 'k5')
    rect(im, 18, FOOT - 16, 18, 17, 'k2'); rect(im, 19, FOOT - 15, 16, 16, 'k5')
    for y in range(FOOT - 14, FOOT + 1, 3): rect(im, 19, y, 16, 1, 'k3')
    if s:
        for x, y in ((37, FOOT - 5), (41, FOOT - 5), (39, FOOT - 9)): rect(im, x, y, 4, 5, 'w3'); rect(im, x, y, 4, 1, 'w5'); rect(im, x, y + 2, 4, 1, 'w1')
    else: sale(im, 4, FOOT - 12)
    return outline(im, 'o0'), p

def garage(s):
    im, p = new(BW, BH), Panes(); top = 44
    a = ('k9', 'k8', 'k7', 'k7') if s else ('k6', 'k6', 'k5', 'k5')
    wall(im, 2, top, 44, FOOT - top + 1, *a, brick=False)
    if s == 2:                                                                  # an office above
        wall(im, 6, top - 14, 24, 14, *a, brick=False); rect(im, 5, top - 15, 26, 2, 'b2')
        for x in (9, 20): p.add(im, x, top - 10, 7, 6, 'k4', s)
    rect(im, 1, top - 2, 46, 4, 'b3' if s else 'k4'); rect(im, 1, top - 2, 46, 1, 'b4' if s else 'k5'); rect(im, 2, top + 5, 44, 2, 'r4' if s else 'k4')
    rect(im, 5, FOOT - 19, 23, 20, 'k2'); rect(im, 6, FOOT - 18, 21, 19, 'k1' if s else 'k4')
    if s:                                                                       # a car on the hoist
        rect(im, 8, FOOT - 6, 17, 1, 'k6'); rect(im, 15, FOOT - 5, 3, 6, 'k5')
        rows(im, 9, FOOT - 14, '....gggg.....\n...gbbgbg....\n.gggggggggggg\ngGGGGGGGGGGGg\n..kk.....kk..\n..kk.....kk..', {'g': 'g4', 'G': 'g3', 'b': 'b4', 'k': 'k0'})
    else:
        for y in range(FOOT - 17, FOOT + 1, 3): rect(im, 6, y, 21, 1, 'k3')
        sale(im, 10, FOOT - 12)
    p.add(im, 32, FOOT - 17, 10, 7, 'k4', s)
    if s:
        for y in (FOOT - 1, FOOT - 5): ball(im, 33, y, 3, 2, 'k0 k1 k2 k3'); rect(im, 32, y, 2, 1, 'k6')
        rect(im, 39, FOOT - 8, 5, 9, 'r4'); rect(im, 39, FOOT - 8, 1, 9, 'r5'); rect(im, 40, FOOT - 7, 3, 2, 'k9'); line(im, 44, FOOT - 6, 45, FOOT - 1, 'k1')
    return outline(im, 'o0'), p

def steelworks(s):
    im, p = new(BW, BH), Panes(); top = 40
    a = ('k5', 'k4', 'k3', 'k2') if s else ('k4', 'k3', 'k3', 'k2')
    for x, h in ((5, 34), (15, 28)) + (((25, 31),) if s == 2 else ()):          # stacks
        for y in range(h):
            w = 3 + (y > h - 8)
            for i in range(-w, w + 1): put(im, x + 2 + i, top - h + y + 2, 'k6' if i < -1 else 'k4' if i < 2 else 'k3')
        for y in (3, 6): rect(im, x - 1, top - h + y, 7, 1, 'r4' if s else 'k5')
    wall(im, 1, top, 45, FOOT - top + 1, *a)
    for x in range(26, 47):                                                     # the hall's roof
        for y in range(top - 10 + abs(x - 36) // 2, top): put(im, x, y, 'k5' if y < top - 9 + abs(x - 36) // 2 else 'k3')
    rect(im, 1, top, 45, 2, 'k6'); rect(im, 1, top + 12, 45, 1, 'k6')
    for x in (4, 12, 20): p.add(im, x, top + 4, 5, 5, 'k2', s)
    p.add(im, 31, top + 4, 11, 5, 'k2', s)
    rect(im, 5, FOOT - 17, 19, 18, 'k1')                                        # the furnace mouth
    if s:
        for y in range(FOOT - 15, FOOT + 1):
            for x in range(7, 22):
                d = math.hypot((x - 14) / 8, (y - FOOT) / 15)
                if d < 1: put(im, x, y, 'o5' if d < .35 else 'o4' if d < .55 else 'r5' if d < .8 else 'r3')
        for k in range(3): rect(im, 28, FOOT - 3 - k * 4, 15, 3, 'k6'); rect(im, 28, FOOT - 3 - k * 4, 15, 1, 'k8'); put(im, 42, FOOT - 2 - k * 4, 'r5')
    else: rect(im, 6, FOOT - 16, 17, 17, 'k2'); sale(im, 29, FOOT - 12)
    return outline(im, 'o0'), p

def bank(s):
    im, p = new(BW, BH), Panes(); top = 36
    a = ('w5', 'w5', 'k8', 'k7') if s else ('k6', 'k6', 'k5', 'k5')
    rect(im, 3, top, 41, FOOT - top - 3, a[2]); rect(im, 3, top, 41, 1, a[0])
    for y in range(12):                                                         # the gable
        for x in range(23 - y * 2, 25 + y * 2): put(im, x, top - 11 + y, a[3] if y > 9 or x < 25 - y * 2 or x > 22 + y * 2 else a[1])
    rect(im, 1, top, 45, 3, a[0]); rect(im, 1, top + 2, 45, 1, 'k5')
    ball(im, 23.5, top - 4, 3, 3, 'o3 o4 o5' if s else 'k4 k5')
    for x in (11, 31): p.add(im, x, top + 9, 5, 14, 'k5', s, False)
    door(im, 19, FOOT - 21, 9, 18, 'g1' if s else 'k3', 'g2' if s else 'k4', s)
    for x in (4, 14 + 11 - 9, 28, 39):                                          # columns
        x = {4: 5, 16: 14, 28: 28 + 1, 39: 38}[x]
        rect(im, x, top + 3, 4, FOOT - top - 6, a[1]); rect(im, x, top + 3, 1, FOOT - top - 6, 'k9' if s else 'k7'); rect(im, x + 3, top + 3, 1, FOOT - top - 6, 'k6' if s else 'k4')
        rect(im, x - 1, top + 3, 6, 1, a[1]); rect(im, x - 1, FOOT - 4, 6, 1, a[1])
    for k in range(3): rect(im, 3 - k, FOOT - 3 + k, 41 + k * 2, 1, ('k9', 'k8', 'k7')[k] if s else 'k5'); 
    rect(im, 1, FOOT, 45, 1, 'k5')
    if s == 2:                                                                  # a golden dome
        ball(im, 23.5, top - 13, 8, 6, 'o2 o3 o4 o5'); rect(im, 15, top - 11, 18, 3, a[1]); rect(im, 23, top - 24, 1, 6, 'k5'); rect(im, 24, top - 24, 5, 3, 'r4')
    if not s: sale(im, 17, FOOT - 13)
    return outline(im, 'o0'), p

def frames_of(f):
    made = [f(s) for s in (0, 1, 2)]
    ims = [m[0] for m in made]
    return ims + [made[1][1].lit(), made[2][1].lit()] + [world.snowed(im, BW)[0] for im in ims]

def car(look, turn):
    """38x22, wheels on row 20, facing right. look: 0 a wreck in the grass, 1 the pickup, 2 with flowers, 3 the long black one."""
    im = new(38, 22); rnd = random.Random(4)
    if look == 3:
        rows(im, 1, 8, '........aaaaaaaaaaaaaa..............\n.......agGGgagGGgagGGgga............\n......aggggaggggaggggggga...........\naaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.\nabbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbo\nrbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbo\nccccccccccccccccccccccccccccccccccck\nccccccccccccccccccccccccccccccccccck\nkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk',
             {'a': 'k6', 'b': 'k4', 'c': 'k1', 'g': 'b1', 'G': 'b4', 'o': 'o5', 'r': 'r4', 'k': 'k8'})
    else:
        a, b, c = (('w3', 'w2', 'w1') if look == 0 else ('r5', 'r4', 'r3'))
        rows(im, 1, 5, '...............aaaaaaaaa............\n..............aagGGgagGGa...........\n..............abgGggagGgga..........\n..............abggggagggga..........\naaaaaaaaaaaaaabbbbbbbbbbbbaaaaaaaaa.\nbbbbbbbbbbbbbcbbbbbbbbbbbbbbbbbbbbbo\nbcbcbcbcbcbcbcbbbbbbbkbbbbbbbbbbbbbo\nrcbcbcbcbcbcbcbbbbbbbbbbbbbbbbbbbbbk\nccccccccccccccccccccccccccccccccccck\nccccccccccccccccccccccccccccccccccck\nkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk',
             {'a': a, 'b': b, 'c': c, 'g': 'k2' if look == 0 else 'b3', 'G': 'k3' if look == 0 else 'b5', 'o': 'k4' if look == 0 else 'o5', 'r': 'r3', 'k': 'k3' if look == 0 else 'k7'})
        if look == 2:
            for x in range(2, 14):
                h = rnd.randrange(1, 4); line(im, x, 8, x, 8 - h, 'g3')
                put(im, x, 8 - h, rnd.choice(('p5', 'o5', 'r5', 'k9', 'b5')))
        if look == 1: rect(im, 3, 6, 5, 3, 'w4'); rect(im, 3, 6, 5, 1, 'w5'); rect(im, 9, 7, 4, 2, 'o4'); rect(im, 9, 7, 4, 1, 'o5')
    for x in (8, 28):
        ball(im, x, 17, 3.6, 3.6, 'k0 k1 k2'); ball(im, x, 17, 1.6, 1.6, 'k6 k8')
        if turn: put(im, x, 16, 'k3'); put(im, x, 18, 'k3')
        else: put(im, x - 1, 17, 'k3'); put(im, x + 1, 17, 'k3')
    outline(im, 'o0')
    if look == 0:
        for _ in range(26): x = rnd.randrange(0, 38); line(im, x, 21, x + rnd.randrange(-1, 2), 21 - rnd.randrange(2, 9), rnd.choice(('g1', 'g2', 'g3', 'g4')))
        for x, y in ((18, 11), (30, 13), (5, 12)): put(im, x, y, 'r2'); put(im, x + 1, y, 'o2')
    return im

def folk():
    """10x16, feet on row 14, facing right: four people, two steps each. The fourth is the one with a sign on strike."""
    out = []
    for hat, coat, dark, legs in (('w1', 'b3', 'b2', 'k3'), ('o4', 'p4', 'p3', 'p2'), ('k3', 'g3', 'g2', 'w1'), ('r3', 'k6', 'k5', 'b1')):
        for step in (0, 1):
            im = new(10, 16); K = {'h': hat, 'c': coat, 'd': dark, 'f': 'w5', 'l': legs, 'b': 'o0', 'e': 'k0'}
            rows(im, 2, 3 + step * 0, '.hhh..\nhhhhh.\n.fefe.\n.ffff.\n.cccd.\nccccd.\nfcccdf\n.cccd.' + ('\n.l..l.\nl...l.\nb...bb' if step == 0 else '\n..ll..\n..ll..\n..bbb.'), K)
            if hat == 'r3': rect(im, 8, 1, 1, 9, 'w3'); rect(im, 5, 0, 5, 4, 'w5'); rect(im, 6, 1, 3, 1, 'r3'); rect(im, 6, 2, 2, 1, 'r3')
            out.append(outline(im, 'o0'))
    return out
