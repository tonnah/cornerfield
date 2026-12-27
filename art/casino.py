"""The casino under the dust of the planet: its dome, the room, the three tables, the wheel and the cards. Places must match src/casino.odin."""
from kit import *
import world
W, H, LIP = world.W, world.H, world.LIP
SUITS = ('.x.x.\nxxxxx\nxxxxx\n.xxx.\n..x..', '..x..\n.xxx.\nxxxxx\n.xxx.\n..x..', '..x..\n.xxx.\nxxxxx\nxxxxx\n..x..', '.xxx.\n.xxx.\nxxxxx\nxx.xx\n..x..')     # hearts, diamonds, spades, clubs
RANKS = dict(zip('23456789TJQKA', ('xxx.\n..x.\nxxx.\nx...\nxxx.', 'xxx.\n..x.\n.xx.\n..x.\nxxx.', 'x.x.\nx.x.\nxxx.\n..x.\n..x.', 'xxx.\nx...\nxxx.\n..x.\nxxx.', 'xxx.\nx...\nxxx.\nx.x.\nxxx.',
    'xxx.\n..x.\n..x.\n.x..\n.x..', 'xxx.\nx.x.\nxxx.\nx.x.\nxxx.', 'xxx.\nx.x.\nxxx.\n..x.\nxxx.', 'x.xxx\nx.x.x\nx.x.x\nx.x.x\nx.xxx', '..x.\n..x.\n..x.\nx.x.\nxxx.', 'xxx.\nx.x.\nx.x.\nxxx.\n..xx', 'x.x.\nx.x.\nxx..\nx.x.\nx.x.', '.x..\nx.x.\nxxx.\nx.x.\nx.x.')))

def dome():
    """44x40, foot on row 37: under the dust, then dug out and lit"""
    out = []
    for k in range(2):
        im = new(44, 40)
        if k == 0:
            ball(im, 21.5, 32, 15, 13, 'k2 k3 k4 k5'); rect(im, 0, 33, 44, 7, (0, 0, 0, 0)); rows(im, 17, 21, '.xxx.xx\nx...x..\nx..x...', {'x': 'p2'})
            ball(im, 8, 33, 9, 5, 'k2 k3 k4'); ball(im, 34, 32, 10, 7, 'k2 k3 k4'); ball(im, 21, 36, 20, 4, 'k2 k3 k4 k5'); line(im, 28, 20, 33, 11, 'k5'); put(im, 33, 10, 'r3')
        else:
            ball(im, 21.5, 34, 19, 20, 'p1 p2 p3 p4'); rect(im, 0, 36, 44, 4, (0, 0, 0, 0))
            for a in range(20, 170, 19): [put(im, round(21.5 + math.cos(math.radians(a)) * r), round(34 - math.sin(math.radians(a)) * r), 'p1') for r in range(9, 20)]
            for a in range(8, 176, 12): x, y = 21.5 + math.cos(math.radians(a)) * 18, 34 - math.sin(math.radians(a)) * 19; put(im, x, y, 'o5')
            rect(im, 15, 22, 14, 14, 'k1'); rect(im, 16, 23, 12, 13, 'o3'); rect(im, 17, 25, 10, 11, 'o5'); rect(im, 21, 23, 2, 13, 'k2')
            rect(im, 2, 35, 40, 2, 'k6'); rect(im, 13, 34, 18, 2, 'r4')
            rect(im, 13, 5, 7, 10, 'k9'); rect(im, 22, 5, 7, 10, 'k9'); rows(im, 14, 7, SUITS[0], {'x': 'r4'}); rows(im, 23, 7, SUITS[2], {'x': 'k1'})
        out.append(outline(im, 'p0'))
    return out

def shell(im, c):
    for x in range(4, 236):
        top = 4 + (max(0, 16 - x) ** 2) * .05 + (max(0, x - 223) ** 2) * .05
        for y in range(round(top), LIP + 1): put(im, x, y, c)
    for x in range(2, 238):
        low = 173 - (max(0, 11 - x) ** 2) * .13 - (max(0, x - 229) ** 2) * .13
        for y in range(LIP + 1, int(low) + 1): put(im, x, y, 'p1' if y < LIP + 4 else 'k2' if (x // 9 + y // 7) % 2 else 'k1')
        put(im, x, LIP + 1, 'o4'); put(im, x, LIP + 2, 'o2'); put(im, x, int(low) + 1, 'k0')

def room():
    rnd = random.Random(4); im = new(W, H); shell(im, 'r1')
    for x in range(4, 236):
        for y in range(4, 86):
            if not at(im, x, y)[3]: continue
            u, v = (x + y) % 16, (x - y) % 16
            put(im, x, y, 'r0' if u == 0 or v == 0 else 'r2' if (u, v) == (8, 8) else 'r1')
    rect(im, 5, 72, 230, 14, 'o0'); rect(im, 5, 72, 230, 1, 'o3'); rect(im, 5, 85, 230, 1, 'o2')
    for x in range(12, 234, 14): rect(im, x, 75, 9, 8, 'o1'); rect(im, x, 75, 9, 1, 'o2')
    for x in range(4, 236):                                                                            # carpet
        for y in range(86, LIP + 1): put(im, x, y, 'p3' if (abs(x % 24 - 12) + abs((y - 86) % 16 - 8)) == 9 else 'p1' if (x + y) % 2 and rnd.random() < .5 else 'p2' if y > 88 else 'p1')
    rect(im, 102, 40, 36, 46, 'o2'); rect(im, 103, 41, 34, 45, 'o4'); rect(im, 106, 44, 28, 42, 'b0')         # the way out, with the night in it
    for x, y in ((110, 50), (121, 47), (129, 56), (114, 62), (125, 67)): put(im, x, y, 'k9')
    ball(im, 120, 88, 13, 12, 'p1 p2 p3'); rect(im, 100, 86, 40, 16, 'p2')
    for y in range(86, LIP + 1):                                                                      # and a runner to it
        w = 12 + (y - 86) // 8; rect(im, 120 - w, y, w * 2, 1, 'r3'); put(im, 120 - w, y, 'o4'); put(im, 119 + w, y, 'o4')
    for s, x0 in ((1, 16), (1, 150)):                                                                 # bottles
        rect(im, x0, 34, 72, 2, 'o3'); rect(im, x0, 36, 72, 1, 'o1'); rect(im, x0, 56, 72, 2, 'o3'); rect(im, x0, 58, 72, 1, 'o1')
        for y in (34, 56):
            x = x0 + 3
            while x < x0 + 67:
                h = rnd.randrange(6, 12); c = rnd.choice((('b2', 'b4'), ('g2', 'g4'), ('r3', 'r5'), ('p3', 'p5'), ('o3', 'o5'))); rect(im, x, y - h, 4, h, c[0]); rect(im, x, y - h, 1, h, c[1]); rect(im, x + 1, y - h - 3, 2, 3, c[0]); put(im, x + 1, y - h - 3, 'k8'); x += rnd.randrange(6, 10)
    for x in (54, 120, 186):                                                                          # lamps
        line(im, x, 4, x, 12, 'k3'); ball(im, x, 16, 8, 4, 'o2 o3 o4 o5'); rect(im, x - 8, 17, 17, 4, (0, 0, 0, 0)); 
        for y in range(17, 21):
            for i in range(x - 8, x + 9): put(im, i, y, 'r1')
        rect(im, x - 3, 17, 7, 2, 'o5')
    return im

def felt():
    rnd = random.Random(5); im = new(W, H); shell(im, 'o1')
    for x in range(4, 236):
        for y in range(4, LIP + 1):
            if not at(im, x, y)[3]: continue
            if at(im, x - 4, y - 4)[3] and at(im, x + 4, y - 4)[3] and x > 8 and x < 231 and y < LIP - 3 and y > 8:
                put(im, x, y, 'g1' if rnd.random() < .985 else 'g0')
            elif not at(im, x, y - 1)[3]: put(im, x, y, 'o3')
            elif rnd.random() < .2: put(im, x, y, 'o0')
    for x in range(9, 231): put(im, x, LIP - 4, 'g0'); put(im, x, 9, 'g0')
    return im

def tables():
    """70x54, foot on row 50"""
    out = []
    def table():
        im = new(70, 54); rect(im, 28, 36, 14, 14, 'o1'); rect(im, 28, 36, 5, 14, 'o2'); ball(im, 34.5, 49, 14, 2, 'o0 o1 o2')
        ball(im, 34.5, 30, 33, 11, 'o1'); ball(im, 34.5, 26, 33, 11, 'o2 o3'); ball(im, 34.5, 25, 30, 9, 'g1 g1 g2'); return im
    for k in range(3):
        a = new(70, 54); ball(a, 34.5, 28, 33, 13, 'k3 k4 k5 k6'); rect(a, 2, 30, 66, 17, 'k4')
        for x in range(2, 68): 
            for y in range(30, 47 + round(math.sin(x * .8) * 1.4)): put(a, x, y, ('k5', 'k4', 'k3', 'k4')[x // 2 % 4])
        out.append(outline(a, 'p0'))
        im = table()
        if k == 0:
            ball(im, 19, 24, 12, 6, 'o1 o2 o3'); ball(im, 19, 23.5, 10, 4.6, 'r3')
            for a_ in range(0, 360, 20): put(im, 19 + math.cos(math.radians(a_)) * 9, 23.5 + math.sin(math.radians(a_)) * 4, 'k1' if a_ // 20 % 2 else 'r4')
            ball(im, 19, 22, 3, 1.6, 'o4 o5'); put(im, 19, 20, 'o5')
            for x in range(8): 
                for y in range(3): rect(im, 34 + x * 3, 20 + y * 4, 2, 3, 'r4' if (x + y) % 2 else 'k1')
        if k == 1:
            for x, y in ((24, 18), (32, 18), (26, 27), (34, 27)): rect(im, x, y, 6, 7, 'k9'); rect(im, x + 2, y + 2, 2, 3, 'r4' if x % 3 else 'k1')
            for x, c in ((48, 'r4'), (53, 'b4')): [rect(im, x, 26 - i * 2, 4, 2, c if i % 2 else 'k8') for i in range(3)]
        if k == 2:
            for x in range(5): rect(im, 19 + x * 7, 22, 5, 7, 'k9'); put(im, 21 + x * 7, 25, 'r4' if x % 2 else 'k1')
            for i, c in enumerate(('o4', 'p4', 'b4')): ball(im, 29 + i * 5, 32, 2.6, 1.4, c)
        out.append(outline(im, 'p0'))
    return out

ORDER = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
def wheel():
    """81x81, turned by the game; the nought is on top. Its numbers are only colours: nobody could read them."""
    im = new(81, 81); c = 40
    for y in range(81):
        for x in range(81):
            r = math.hypot(x - c, y - c); a = (math.degrees(math.atan2(x - c, c - y)) + 360 / 74) % 360; i = int(a / 360 * 37)
            if r > 39.5: continue
            if r > 38: k = 'o0'
            elif r > 32: k = 'o2' if r < 36 else 'o3'
            elif r > 31: k = 'o4'
            elif r > 17.5: k = ('g3' if i == 0 else 'r4' if i % 2 else 'k1') if r > 24.5 else ('g1' if i == 0 else 'r2' if i % 2 else 'k0')
            elif r > 16.5: k = 'o4'
            else: k = 'o2' if (a // 45) % 2 else 'o1'
            if 17.5 < r <= 31 and abs((a / 360 * 37) % 1 - 0) * r * .17 < .45: k = 'o4'
            put(im, x, y, k)
    for a in range(0, 360, 45): put(im, c + math.cos(math.radians(a)) * 35, c + math.sin(math.radians(a)) * 35, 'o5')
    for d in range(-9, 10): put(im, c + d, c, 'o5'); put(im, c, c + d, 'o5')
    ball(im, c, c, 4, 4, 'o3 o4 o5'); return [im]

def playing():
    out = []
    for s in range(4):
        for r in '23456789TJQKA':
            im = new(17, 23); ink = 'r4' if s < 2 else 'k1'; K = {'x': ink}
            rect(im, 1, 0, 15, 23, 'k0'); rect(im, 0, 1, 17, 21, 'k0'); rect(im, 1, 1, 15, 21, 'k9'); rect(im, 1, 21, 15, 1, 'k7')
            rows(im, 2, 3, RANKS[r], K); rows(im, 10 if r == 'T' else 9, 3, SUITS[s], K)
            if r in 'JQK':
                rect(im, 4, 10, 9, 11, {'J': 'b3', 'Q': 'p4', 'K': 'r4'}[r]); ball(im, 8, 15, 3, 3, 'g3 g4 g5'); put(im, 7, 15, 'k0'); put(im, 9, 15, 'k0')
                rows(im, 5, 11, {'J': '.....oo\n.....o.', 'Q': 'o..o..o\n.ooooo.', 'K': 'o.o.o.o\nooooooo'}[r], {'o': 'o5'})
            else:
                big = Image.new('RGBA', (5, 5)); rows(big, 0, 0, SUITS[s], K); im.alpha_composite(big.resize((10, 10), 0), (3, 10))
            out.append(im)
    im = new(17, 23); rect(im, 1, 0, 15, 23, 'k0'); rect(im, 0, 1, 17, 21, 'k0'); rect(im, 1, 1, 15, 21, 'p5'); rect(im, 2, 2, 13, 19, 'p2')
    for y in range(3, 20):
        for x in range(3, 14):
            if (x + y) % 4 == 0 or (x - y) % 4 == 0: put(im, x, y, 'p3')
    ball(im, 8, 11, 3.4, 3.4, 'o3 o4 o5'); rows(im, 6, 9, '.ppp.\np....\nppp.p\np....\n.ppp.', {'p': 'p1'}); out.append(im)
    return out
