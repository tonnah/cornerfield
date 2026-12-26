"""The pasture behind the hedge: its ground, barn, fences, animals, and those who come for them. Places must match src/animals.odin."""
from kit import *
import world
W, H, LIP = world.W, world.H, world.LIP

def ground():
    """The pasture itself: the same earth, no beds; hills and trees at the back, worn paths."""
    rnd = random.Random(9)
    im = new(W, H)
    for x0, y0, rx, ry in ((40, 88, 60, 22), (128, 90, 70, 26), (206, 88, 48, 20)):                     # hills behind
        for y in range(y0 - ry, y0 + 6):
            for x in range(x0 - rx, x0 + rx):
                if not 4 < x < 236: continue
                d = ((x - x0) / rx) ** 2 + ((y - y0) / ry) ** 2
                if d < 1: put(im, x, y, 'g3' if d > .93 and y < y0 - 4 else 'g2' if d > .8 or rnd.random() < .06 else 'g1')
    for x, y, r in ((74, 74, 8), (84, 70, 9), (95, 75, 8), (150, 68, 8), (161, 65, 10), (173, 69, 8), (184, 73, 7), (224, 78, 9), (232, 83, 6)):
        clump(im, x, y, r, r * .95, 'g0 g1 g1 g2 g3 g4', rnd)
    base = world.island()
    im.alpha_composite(base)
    for _ in range(90):                                                                                  # clover
        x, y = rnd.randrange(8, 232), rnd.randrange(100, LIP - 2)
        put(im, x, y, 'g4'); put(im, x + 1, y, 'g4'); put(im, x, y - 1, 'g5'); put(im, x + 1, y + 1, 'g1')
    for x in range(20, 62):                                                                              # trodden before the barn
        for y in range(98, 106):
            if ((x - 40) / 20) ** 2 + ((y - 101) / 4.5) ** 2 + rnd.uniform(-.2, .2) < 1: put(im, x, y, rnd.choice(('w2', 'w2', 'w3', 'o2')))
    return im

def barn(w, h):
    """Red boards, a white-edged door, hay in the loft. The foot is on the last row but one."""
    im = new(w, h); foot = h - 2; cx = w // 2; eave = round(h * .47); half = w // 2 - 3
    def roof_w(y):                                                                                       # a gambrel: steep, then steeper
        t = (y - 2) / (eave - 2)
        return half * (t / .4 * .55 if t < .4 else .55 + (t - .4) / .6 * .5)
    for y in range(2, foot + 1):
        e = roof_w(y) if y < eave else half - 1
        for x in range(round(cx - e), round(cx + e) + 1):
            u = (x - cx) / half
            seam = (x - cx) % 5 == 0
            put(im, x, y, ('r3' if seam else 'r4' if u < -.1 else 'r3') if u < .55 else ('r2' if seam else 'r3'))
    for y in range(2, eave + 2):
        e = round(roof_w(y))
        for k in range(3):
            put(im, cx - e - 1 + k, y, ('k5', 'k6', 'k4')[k]); put(im, cx + e + 1 - k, y, ('k3', 'k4', 'k3')[k])
    rect(im, cx - half + 2, eave, half * 2 - 3, 1, 'r2')
    dw, dh = round(w * .19), round(h * .34)                                                              # the door
    rect(im, cx - dw, foot - dh, dw * 2 + 1, dh + 1, 'k8'); rect(im, cx - dw + 1, foot - dh + 1, dw * 2 - 1, dh, 'r2')
    line(im, cx - dw + 1, foot - dh + 1, cx + dw - 1, foot, 'k8'); line(im, cx + dw - 1, foot - dh + 1, cx - dw + 1, foot, 'k8'); rect(im, cx, foot - dh, 1, dh + 1, 'k7')
    lw = max(round(w * .09), 3); ly = round(h * .24)                                                     # the loft
    rect(im, cx - lw - 1, ly - 1, lw * 2 + 3, lw * 2 + 2, 'k8'); rect(im, cx - lw, ly, lw * 2 + 1, lw * 2, 'o0')
    ball(im, cx, ly + lw * 2 - 1, lw, lw * .8, 'o3 o4 o5')
    rect(im, cx - lw - 1, ly + lw * 2, lw * 2 + 3, 1, 'k7')
    outline(im, 'o0')
    rnd = random.Random(3)
    for x in range(3, w - 3): line(im, x, h - 1, x, h - 1 - rnd.randrange(0, 4), rnd.choice(('g1', 'g2', 'g3')))
    return im

def fence(l):
    """240x26, foot on row 24. Broken sticks, whole rails, boards, stone with a rail over it."""
    im = new(W, 26); rnd = random.Random(7)
    if l == 3:
        for x in range(4, 236):
            for y in range(12, 25):
                r = (y - 12) // 4; seam = (y - 12) % 4 == 3 or (x + r * 4) % 9 == 0
                put(im, x, y, 'k3' if seam else ('k7', 'k6', 'k5')[min(r, 2)] if (x // 9 + r) % 3 else 'k6')
        rect(im, 4, 11, 232, 1, 'k8')
    for i, x in enumerate(range(8, 234, 12)):
        t = 6 if l < 2 else 3
        lean = rnd.choice((-1, 0, 1, 2)) if l == 0 else 0
        a, b = ('w3', 'w1') if l == 0 else ('w5', 'w3')
        for y in range(t, 12 if l == 3 else 25): put(im, x + lean * (24 - y) // 14, y, a); put(im, x + 1 + lean * (24 - y) // 14, y, a); put(im, x + 2 + lean * (24 - y) // 14, y, b)
        if i == 18: continue
        for k, y in enumerate((9, 16) if l < 2 else (6, 11, 16, 21) if l == 2 else (6,)):
            if l == 0 and rnd.random() < .33: continue
            d = rnd.randrange(-1, 4) if l == 0 else 0
            for s in range(3, 12): put(im, x + s, y + d * s // 12, a if l == 0 else 'w4'); put(im, x + s, y + 1 + d * s // 12, b if l == 0 else 'w2')
    outline(im, 'o0', below=False)
    for x in range(4, 236):
        if rnd.random() < .7: line(im, x, 25, x, 25 - rnd.randrange(1, 5 if l else 8), rnd.choice(('g1', 'g2', 'g3')))
    return im

def coop():
    im = new(34, 34)
    rect(im, 5, 25, 2, 7, 'w2'); rect(im, 26, 25, 2, 7, 'w1')
    rect(im, 4, 12, 26, 14, 'w4')
    for y in (15, 19, 23): rect(im, 4, y, 26, 1, 'w3')
    rect(im, 28, 12, 2, 14, 'w2')
    for y in range(2, 13):
        e = 5 + y
        for x in range(17 - e, 17 + e): put(im, x, y, 'b2' if (y + x // 4 % 2) % 3 == 0 else 'b3' if x < 17 else 'b2')
    ball(im, 11, 19, 3.6, 4.4, 'o0'); rect(im, 8, 19, 7, 5, 'o0'); rect(im, 19, 16, 7, 5, 'o0'); ball(im, 22, 19, 3, 1.6, 'o3 o4 o5')
    for k in range(7): put(im, 11 - k, 25 + k, 'w4'); put(im, 12 - k, 25 + k, 'w3')
    return outline(im, 'o0')

def kennel():
    im = new(22, 20)
    rect(im, 3, 8, 16, 11, 'w3'); rect(im, 3, 13, 16, 1, 'w2'); rect(im, 17, 8, 2, 11, 'w1')
    for y in range(1, 9):
        for x in range(10 - y - 1, 12 + y + 1): put(im, x, y, 'r4' if x < 11 else 'r3')
    ball(im, 10, 14, 3.4, 4, 'o0'); rect(im, 7, 14, 7, 5, 'o0')
    return outline(im, 'o0')

# ------------------------------------------------------------ those on four legs
# Each is made of a body, a head that can go down to the grass, and legs in one of four steps.

STEP = [(0, 0, 0, 0), (1, 0, -1, 0), (0, -1, 0, 1), (-1, 0, 1, 0), (0, 1, 0, -1)]   # shift of each leg: near back, far back, near front, far front
def legs(im, xs, y, n, a, b, hoof, step, wide=2):
    for i, x in enumerate((xs[1], xs[3], xs[0], xs[2])):
        d = STEP[step][i]; far = i < 2; lift = 1 if step in (2, 4) and d else 0
        for k in range(n - lift): rect(im, x + (d if k > n // 2 else 0), y + k, wide, 1, hoof if k == n - lift - 1 else b if far else a)

def set_of(make):
    """idle 0-1, walk 2-5, eat 6-7"""
    return [make(0, 0, 0), make(0, 0, 1), make(1, 0, 0), make(2, 0, 0), make(3, 0, 0), make(4, 0, 0), make(0, 1, 0), make(0, 1, 1)]

def cow(step, eat, t):
    """34x26, feet on row 24"""
    im = new(34, 26)
    line(im, 4, 9, 2 + t, 17, 'k7'); rect(im, 1 + t, 17, 2, 3, 'k2')
    legs(im, (6, 9, 20, 23), 17, 8, 'k8', 'k6', 'k2', step, 3)
    rows(im, 4, 7, '.wwwwwwwwwwwwwwwwwwwww.\nwwwwwwwwwwwwwwwwwwwwwww\nwwwwwwwwwwwwwwwwwwwwwww\nwwwwwwwwwwwwwwwwwwwwwww\nwwwwwwwwwwwwwwwwwwwwwww\nwwwwwwwwwwwwwwwwwwwwwww\nwwwwwwwwwwwwwwwwwwwwwwl\nllwwwwwwwwwwwwwwwwwwwll\nllllllllllllllllllllll.\n.ssllllllllllllllllss..', {'w': 'k9', 'l': 'k8', 's': 'k7'})
    rows(im, 5, 7, '..bbbb......bbbbb....\n.bbbbbbb...bbbbbbbb..\n.bbbbbbb...bbbbbbbb..\n..bbbbb.....bbbbbb...\n...bbb.......bbbb....\n.......bbb...........\n......bbbbb..........\n......bbbb...........', {'b': 'k3'})
    for x in (7, 8, 9, 17, 18, 19): put(im, x, 7, 'k4')
    rect(im, 9, 17, 5, 2, 'p5'); put(im, 10, 19, 'p4'); put(im, 12, 19, 'p4')
    x, y = (24, 12 + t) if eat else (23, 2 + t % 1)
    if eat: rect(im, 23, 9, 4, 6, 'k8')
    rows(im, x, y, '.h....h..\n.hh..hh..\neekkkkee.\n..kwwkk..\n..kwwokk.\n..kwwkkk.\n..wwwwppp\n...wwpppn\n....pppp.', {'h': 'w5', 'e': 'p4', 'k': 'k3', 'w': 'k9', 'o': 'k0', 'p': 'p5', 'n': 'p3'})
    if not eat: rect(im, 22, 10, 3, 3, 'k3'); rect(im, 24, 12, 3, 1, 'o4'); put(im, 26, 13, 'o5')
    return outline(im, 'o0')

def sheep(wool):
    def make(step, eat, t):
        """24x20, feet on row 18"""
        im = new(24, 20); legs(im, (6, 8, 14, 16), 13, 6, 'k3', 'k2', 'k1', step)
        if wool:
            ball(im, 11, 9, 9, 5.6, 'k6 k7 k8 k9 k9')
            for x, y in ((4, 6), (8, 4), (13, 4), (17, 6), (3, 10), (6, 13), (11, 14), (16, 13), (19, 9)): ball(im, x, y, 2.2, 2, 'k7 k8 k9')
            for x, y in ((8, 8), (13, 7), (10, 11), (15, 10), (5, 9)): put(im, x, y, 'k7'); put(im, x + 1, y + 1, 'k7'); put(im, x + 2, y, 'k7')
        else:
            ball(im, 11, 10, 7.4, 3.8, 'w4 w5 k8 k9')
            for x in (7, 11, 15): line(im, x, 8, x, 12, 'w5')
        y = 9 + t if eat else 4; x = 17
        rows(im, x, y, '.ww..\nwkkk.\nkkokk\n.kkkk\n.kkk.', {'w': 'k9', 'k': 'k3', 'o': 'k8'}); put(im, x - 1, y + 2, 'k4')
        return outline(im, 'o1')
    return set_of(make)

def goat(step, eat, t):
    """24x22, feet on row 20"""
    im = new(24, 22); legs(im, (5, 7, 13, 15), 14, 7, 'w4', 'w2', 'o0', step)
    rows(im, 3, 7, 'f.............\nff...aaaaaaa..\n.faaaaaaaaaaaa\n.aaaaaaaaaaaaa\n.abbbbaaaaaaab\n.bbbbbbbbbbbb.\n..bbkkkkkbbb..', {'a': 'w5', 'f': 'k9', 'b': 'w4', 'k': 'w3'})
    for x in (9, 10, 11): put(im, x, 9, 'w3'); put(im, x, 10, 'w3')
    x, y = (15, 9 + t) if eat else (14, 1)
    if not eat: rect(im, 14, 7, 3, 4, 'w5'); put(im, 16, 10, 'w4')
    rows(im, x, y, 'h.h.....\n.h.h....\n.hhaa...\neeaaaa..\n..aaoaa.\n..aaaaaa\n...aaabb\n....c...\n....c...', {'h': 'k5', 'a': 'w5', 'e': 'w3', 'o': 'k0', 'b': 'w3', 'c': 'k8'})
    return outline(im, 'o0')

def wild(tall, C1):
    """fox and coyote: 28x18, feet on row 16. walk 0-3, run 4-5, lying low 6"""
    def make(step, low=0, stretch=0):
        im = new(28, 18); y = 6 + low
        legs(im, (9, 11, 17, 19), 10 + low, 7 - low, C1['b'], C1['d'], C1['k'], step, 2 if tall else 1)
        if stretch:
            im = new(28, 18); y = 6; s = stretch
            for a, b in (((9, 11), (5, 15)), ((11, 11), (8, 16)), ((18, 11), (22, 15)), ((19, 11), (25, 14))) if s == 1 else (((9, 11), (13, 15)), ((10, 11), (11, 16)), ((18, 11), (15, 15)), ((19, 11), (17, 16))): line(im, *a, *b, C1['b']); put(im, *b, C1['k'])
        tail = ((1, 0), (2, 0), (3, 1), (4, 1), (5, 2), (6, 2), (7, 2)) if stretch else ((1, 5), (2, 4), (3, 4), (4, 3), (5, 2), (6, 2), (7, 1))
        for i, (x, d) in enumerate(tail):
            for k in range(3 if i > 0 else 2): put(im, x, y + d + k, 'k9' if i < 2 else C1['a'] if k == 0 else C1['b'])
        rows(im, 7, y, '..aaaaaaaaaa..\naaaaaaaaaaaaaa\nbbbbbbbbbbbbbb\nbbbbbbbbbbbbbb\n.bwwwwwwwwbbb.' + ('\n..bwwwwwwbb...' if tall else ''), {'a': C1['a'], 'b': C1['b'], 'w': C1['w']})
        rows(im, 18, y - 4 + (2 if low else 0), 'k..k....\naa.aa...\naaaaa...\naaoaabbb\nbbaaaaak\n.wwwwww.\n..www...', {'a': C1['a'], 'b': C1['b'], 'k': 'k1', 'o': 'k0' if not tall else 'o5', 'w': 'k9' if not tall else 'k8'})
        return outline(im, 'o0')
    return [make(1), make(2), make(3), make(4), make(0, 0, 1), make(0, 0, 2), make(0, 1)]
def fox(): return wild(False, {'a': 'r5', 'b': 'o3', 'd': 'r2', 'k': 'o0', 'w': 'k9'})
def coyote(): return wild(True, {'a': 'k5', 'b': 'k4', 'd': 'k2', 'k': 'k1', 'w': 'w4'})

def dog():
    """24x18, feet on row 16. idle 0-1 sitting, run 2-5, bark 6-7"""
    K = {'k': 'k2', 'K': 'k4', 'w': 'k9', 's': 'k7', 'o': 'o4', 'n': 'k0', 'r': 'r4', 'p': 'p5'}
    head = 'kk..k...\nkkkwkk..\n.kkwok..\n.kkwwwwn\n..kwwww.\n..rrr...'
    bark = 'kk..k...\nkkkwkk..\n.kkwokwn\n.kkwwww.\n..kwp...\n..rrrww.'
    out = []
    for t in (0, 1):
        im = new(24, 18)
        rows(im, 5, 8, '......kww..\n....kkkww..\n...kkkkww..\n..kkkkkww..\n..kkkkkww..\n..kkkkk.w..\n.kkkkkk.ww.\n.wwwww..www'[0:], K); line(im, 5, 15, 3, 13 - t * 2, 'k2'); put(im, 3, 12 - t * 2, 'k9')
        rows(im, 10, 3, head, K); out.append(outline(im, 'k0'))
    def stand(step, h, dy=0):
        im = new(24, 18); legs(im, (6, 8, 14, 16), 11, 6, 'k9', 'k6', 'k7', step)
        rows(im, 5, 7, '.kkkkkkkkww.\nkkkkkkkkkwww\nkkkkkkkkkwww\nKkkkkkkkwww.\n..wwwwwwww..', K); line(im, 5, 8, 2, 5, 'k2'); put(im, 1, 4, 'k9'); put(im, 2, 4, 'k9')
        rows(im, 14, 2 + dy, h, K); return outline(im, 'k0')
    return out + [stand(1, head), stand(2, head, -1), stand(3, head), stand(4, head, -1), stand(0, head), stand(0, bark, -1)]

def goods():
    """12x12: an egg, a cheese, wool, a can of milk"""
    out = []
    im = new(12, 12); ball(im, 5.5, 6, 3.4, 4.2, 'w4 w5 k8 k9 k9'); out.append(outline(im, 'o0'))
    im = new(12, 12); rows(im, 1, 3, '.....yyy.\n...yyyyyy\n.yyyyyyyy\nooooooooo\nooboooboo\noooooooo.\nooobooooo', {'y': 'o5', 'o': 'o4', 'b': 'o2'}); out.append(outline(im, 'o0'))
    im = new(12, 12); ball(im, 5.5, 6, 4.2, 3.8, 'k6 k7 k8 k9'); line(im, 3, 4, 8, 8, 'k6'); line(im, 5, 3, 9, 6, 'k7'); line(im, 2, 6, 6, 9, 'k6'); out.append(outline(im, 'b1'))
    im = new(12, 12); rect(im, 4, 1, 4, 1, 'k5'); rect(im, 4, 2, 4, 2, 'k8'); rect(im, 3, 4, 6, 6, 'k7'); rect(im, 3, 4, 2, 6, 'k9'); rect(im, 8, 4, 1, 6, 'k5'); rect(im, 3, 6, 6, 1, 'b4'); out.append(outline(im, 'k1'))
    return out

def cards():
    """20x16 for the rail: hen, goat, sheep, cow, clover, fence, dog"""
    def of(f, box, dx=0, dy=0): im = new(20, 16); im.paste(f.crop(box), (dx, dy)); return im
    out = [of(world.hen()[0], (0, 0, 16, 16), 2, 0), of(goat(0, 0, 0), (4, 0, 24, 16)), of(sheep(1)[0], (3, 1, 23, 17)), of(cow(0, 0, 0), (14, 0, 34, 16))]
    im = new(20, 16); line(im, 10, 9, 8, 15, 'g2'); line(im, 11, 9, 9, 15, 'g1')
    for x, y in ((6, 5), (13, 5), (9.5, 9)): ball(im, x, y, 3.4, 3.2, 'g1 g2 g3 g4 g5'); put(im, x, y, 'g5'); put(im, x + 1, y + 1, 'g5')
    out.append(outline(im, 'g0'))
    im = new(20, 16)
    for y in (5, 10): rect(im, 1, y, 18, 2, 'w4'); rect(im, 1, y + 1, 18, 1, 'w2')
    for x in (3, 9, 15): rect(im, x, 2, 3, 13, 'w5'); rect(im, x + 2, 2, 1, 13, 'w3'); put(im, x + 1, 1, 'w5')
    out.append(outline(im, 'o0')); out.append(of(dog()[0], (3, 1, 23, 17)))
    return out
