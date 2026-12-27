"""The city's second street: five more buildings, the tram there, acts, cures and floors. Places must match src/uptown.odin."""
from kit import *

def theatre():
    """60x68, foot on row 65"""
    im = new(60, 68)
    rect(im, 4, 22, 52, 44, 'r2'); rect(im, 4, 22, 6, 44, 'r3'); rect(im, 50, 22, 6, 44, 'r1')
    ball(im, 29.5, 22, 22, 15, 'r2 r3 r4 r5'); rect(im, 4, 23, 52, 12, 'r2'); rect(im, 4, 23, 6, 12, 'r3'); rect(im, 50, 23, 6, 12, 'r1')
    for x in range(4, 56, 4): rect(im, x, 22, 2, 2, 'o5'); rect(im, x + 2, 22, 2, 2, 'o3')
    rect(im, 12, 28, 36, 14, 'o4'); rect(im, 13, 29, 34, 12, 'k1'); rows(im, 16, 31, 'xx...xx.....xx...xx\nx.x.x.x....x..x.x..x\nx.....x....x....x..x\nx.x.x.x....x.xx.x..x\nx..x..x....x....x..x\n.x...x......x..x.xx.\n..xxx........xx.....', {'x': 'o5'})      # a glad mask and a sad one, more or less
    rect(im, 13, 29, 34, 12, 'k1'); ball(im, 22, 35, 5, 4.6, 'k9'); ball(im, 37, 35, 5, 4.6, 'p5')
    for x, d in ((22, 1), (37, -1)):
        for i in (-2, 2): put(im, x + i, 33, 'k0')
        for i in (-2, -1, 0, 1, 2): put(im, x + i, 37 + (d if abs(i) < 2 else 0), 'k0')
    rect(im, 9, 44, 42, 4, 'o5'); rect(im, 9, 47, 42, 1, 'o3')
    for x in range(10, 50, 3): put(im, x, 45, 'k9')
    rect(im, 12, 48, 36, 18, 'p0')
    for x in range(12, 48): 
        w = min(x - 12, 47 - x); 
        if w < 11: rect(im, x, 48, 1, 18 - (w // 4), 'r4' if x % 3 else 'r3')
    rect(im, 24, 52, 12, 14, 'o2'); rect(im, 25, 53, 10, 13, 'o4'); rect(im, 29, 53, 2, 13, 'o1'); rect(im, 10, 64, 40, 2, 'k6')
    rect(im, 29, 2, 1, 6, 'k6'); rows(im, 30, 2, 'rrrr\nrrr.\nrr..', {'r': 'o5'}); return outline(im, 'p0')

def clinic():
    """46x54, foot 51"""
    im = new(46, 54)
    rect(im, 4, 20, 38, 32, 'k8'); rect(im, 4, 20, 6, 32, 'k9'); rect(im, 36, 20, 6, 32, 'k6'); rect(im, 4, 46, 38, 2, 'g4')
    ball(im, 22.5, 19, 19, 11, 'g2 g3 g4 g5'); rect(im, 4, 20, 38, 11, 'k8'); rect(im, 4, 20, 6, 11, 'k9'); rect(im, 36, 20, 6, 11, 'k6'); rect(im, 3, 19, 40, 2, 'k9')
    ball(im, 22.5, 13, 6.5, 6.5, 'k9'); rect(im, 21, 9, 4, 9, 'r4'); rect(im, 18, 12, 10, 3, 'r4')
    for x in (8, 32): rect(im, x, 26, 7, 8, 'k3'); rect(im, x + 1, 27, 5, 6, 'b4'); rect(im, x + 1, 27, 2, 6, 'b5')
    rect(im, 16, 34, 14, 18, 'k4'); rect(im, 17, 35, 6, 17, 'b3'); rect(im, 23, 35, 6, 17, 'b4'); rect(im, 22, 35, 2, 17, 'k5'); rect(im, 14, 31, 18, 3, 'g4'); rect(im, 14, 31, 18, 1, 'g5')
    for x in (7, 34): rect(im, x, 48, 5, 4, 'o2'); clump(im, x + 2, 45, 3.4, 3.4, 'g2 g3 g4 g5', random.Random(x))
    return outline(im, 'p0')

def vault():
    """46x56, foot 53"""
    im = new(46, 56)
    rect(im, 5, 14, 36, 40, 'k4'); rect(im, 5, 14, 5, 40, 'k5'); rect(im, 36, 14, 5, 40, 'k3')
    for y in range(18, 52, 8): rect(im, 5, y, 36, 1, 'k3')
    for y in range(14, 54, 8): put(im, 7, y, 'k7'); put(im, 38, y, 'k6')
    rect(im, 3, 10, 40, 5, 'k6'); rect(im, 3, 10, 40, 1, 'k8'); rect(im, 9, 5, 28, 5, 'k5'); rect(im, 9, 5, 28, 1, 'k7'); rows(im, 20, 1, '.xxxxx\nxx....\nxxxxx.\nxx....\n.xxxxx', {'x': 'p5'})
    ball(im, 22.5, 32, 14, 14, 'o2 o3 o4 o5'); ball(im, 22.5, 32, 11.5, 11.5, 'k4 k5 k6 k7'); ball(im, 22.5, 32, 7, 7, 'k3 k4 k5')
    for a in range(0, 360, 45): put(im, round(22.5 + math.cos(math.radians(a)) * 12.6), round(32 + math.sin(math.radians(a)) * 12.6), 'k9')
    for d in range(-6, 7): put(im, 22 + d, 32, 'o5'); put(im, 22, 32 + d, 'o5')
    ball(im, 22, 32, 2, 2, 'o4 o5'); rect(im, 3, 51, 40, 3, 'k6'); rect(im, 3, 51, 40, 1, 'k8'); return outline(im, 'p0')

def embassy():
    """46x64, foot 61"""
    im = new(46, 64)
    rect(im, 5, 28, 36, 34, 'w5'); rect(im, 5, 28, 5, 34, 'k9'); rect(im, 36, 28, 5, 34, 'w4')
    for i, (x, c) in enumerate(((6, 'r'), (15, 'b'), (25, 'p'), (34, 'o'))):                             # a flag for each of them
        rect(im, x + 2, 3 + i % 2 * 2, 1, 20, 'k6')
        rect(im, x + 3, 3 + i % 2 * 2, 6, 5, c + '4'); rect(im, x + 3, 3 + i % 2 * 2, 6, 2, c + '5')
    for y in range(8): rect(im, 22 - y * 5 // 2, 19 + y, 2 + y * 5, 1, 'b3' if y % 3 else 'b4')
    rect(im, 3, 26, 40, 3, 'k8'); rect(im, 3, 26, 40, 1, 'k9')
    for x in (8, 32): rect(im, x, 33, 6, 9, 'o1'); rect(im, x + 1, 34, 4, 7, 'o5'); rect(im, x + 1, 37, 4, 1, 'o3'); rect(im, x, 46, 6, 7, 'o1'); rect(im, x + 1, 47, 4, 5, 'o4')
    for x in (15, 28): rect(im, x, 32, 3, 28, 'k9'); rect(im, x + 2, 32, 1, 28, 'k7')
    rect(im, 14, 30, 18, 2, 'k8'); rect(im, 19, 38, 8, 22, 'w1'); rect(im, 20, 39, 6, 21, 'w3'); rect(im, 20, 39, 6, 4, 'b4'); rect(im, 22, 43, 1, 17, 'w1'); put(im, 24, 51, 'o5')
    rect(im, 3, 59, 40, 3, 'k7'); rect(im, 3, 59, 40, 1, 'k9'); rect(im, 18, 59, 10, 3, 'r4'); return outline(im, 'p0')

def tower():
    """36x26, foot 23: the hall that the floors stand on"""
    im = new(36, 26); rect(im, 2, 4, 32, 20, 'b1'); rect(im, 2, 4, 32, 2, 'k8'); rect(im, 2, 6, 32, 1, 'k5')
    for x in (4, 11, 21, 28): rect(im, x, 9, 5, 12, 'o4'); rect(im, x, 9, 5, 3, 'o5')
    rect(im, 14, 9, 8, 15, 'p0'); rect(im, 15, 10, 3, 14, 'b3'); rect(im, 18, 10, 3, 14, 'b4'); rect(im, 12, 6, 12, 3, 'p4'); rect(im, 12, 6, 12, 1, 'p5'); rect(im, 2, 22, 32, 2, 'k6'); return outline(im, 'p0')

def floors():
    """32x9 each: flats, a garden, a studio, and the crane that waits on top"""
    out = []; rnd = random.Random(6)
    im = new(32, 9); rect(im, 0, 0, 32, 9, 'b2'); rect(im, 0, 0, 3, 9, 'b3'); rect(im, 0, 8, 32, 1, 'k7')
    for x in range(4, 30, 7): rect(im, x, 2, 4, 5, rnd.choice(('o5', 'o4', 'b4'))); rect(im, x + 1, 2, 1, 5, 'b1')
    out.append(im)
    im = new(32, 9); rect(im, 0, 0, 32, 9, 'g0'); rect(im, 0, 8, 32, 1, 'k7'); rect(im, 0, 0, 1, 8, 'k7'); rect(im, 31, 0, 1, 8, 'k7'); rect(im, 0, 0, 32, 1, 'k6')
    for x in (4, 11, 18, 26): clump(im, x + 1, 5, 4, 3.6, 'g1 g2 g3 g4 g5', rnd); put(im, x, 4, rnd.choice(('p5', 'r5', 'o5')))
    rect(im, 1, 7, 30, 1, 'w2'); out.append(im)
    im = new(32, 9); rect(im, 0, 0, 32, 9, 'p2'); rect(im, 0, 0, 3, 9, 'p3'); rect(im, 0, 8, 32, 1, 'k7'); rect(im, 4, 2, 24, 4, 'p0')
    for x in range(5, 27, 2): h = rnd.randrange(1, 4); rect(im, x, 6 - h, 1, h, 'p5' if h < 3 else 'b5')
    out.append(im)
    im = new(32, 9); rect(im, 2, 7, 28, 2, 'k5'); rect(im, 21, 0, 2, 8, 'o4'); rect(im, 6, 0, 22, 1, 'o5'); line(im, 9, 1, 9, 5, 'k7'); rect(im, 8, 5, 3, 1, 'k8'); out.append(im)
    return out

def tram():
    """24x28, foot 26: only the post, then the car"""
    a = new(24, 28); rect(a, 10, 8, 3, 18, 'k5'); rect(a, 10, 8, 1, 18, 'k7'); rect(a, 5, 24, 13, 2, 'k6'); rect(a, 4, 4, 15, 7, 'k7'); rect(a, 5, 5, 13, 5, 'p2'); rows(a, 7, 5, '....x....\n....xx...\nxxxxxxx..\n....xx...\n....x....', {'x': 'p5'})
    im = new(24, 28); rect(im, 2, 24, 20, 2, 'k6'); rect(im, 2, 24, 20, 1, 'k8'); rect(im, 2, 6, 20, 16, 'p3'); rect(im, 3, 5, 18, 1, 'p4'); rect(im, 2, 6, 20, 2, 'p5'); rect(im, 2, 18, 20, 2, 'o5')
    rect(im, 4, 9, 6, 7, 'b4'); rect(im, 4, 9, 2, 7, 'b5'); rect(im, 14, 9, 6, 7, 'b4'); rect(im, 14, 9, 2, 7, 'b5'); rect(im, 11, 9, 2, 12, 'p1'); rect(im, 4, 22, 5, 2, 'k3'); rect(im, 15, 22, 5, 2, 'k3'); rect(im, 11, 1, 2, 4, 'k6'); rect(im, 7, 1, 10, 1, 'k7')
    return [outline(a, 'p0'), outline(im, 'p0')]

def acts():
    """16x16: fire eater, drums, acrobat, opera, bubbles, magician"""
    out = []
    im = new(16, 16); line(im, 3, 13, 8, 8, 'w3'); line(im, 4, 13, 9, 8, 'w2'); ball(im, 10, 6, 3.4, 4.4, 'r4 r5 o4 o5'); put(im, 11, 1, 'o5'); put(im, 12, 3, 'r5'); out.append(im)
    im = new(16, 16); rect(im, 3, 6, 10, 7, 'r4'); rect(im, 3, 6, 3, 7, 'r5'); ball(im, 7.5, 6, 5, 2, 'k7 k8 k9'); [line(im, x, 8, x + 2, 12, 'o5') for x in (3, 6, 9)]; line(im, 2, 1, 6, 5, 'w5'); line(im, 13, 1, 9, 5, 'w5'); out.append(im)
    im = new(16, 16); ball(im, 7.5, 11, 3.4, 3.4, 'b3 b4 b5'); rect(im, 7, 4, 2, 4, 'p4'); ball(im, 7.5, 2.6, 1.5, 1.5, 'g4 g5'); line(im, 3, 3, 7, 5, 'p5'); line(im, 12, 3, 8, 5, 'p5'); out.append(im)
    im = new(16, 16); rect(im, 5, 3, 1, 9, 'k9'); rect(im, 11, 2, 1, 9, 'k9'); rect(im, 5, 2, 7, 2, 'k9'); ball(im, 4, 12, 2, 1.6, 'k9'); ball(im, 10, 11, 2, 1.6, 'k9'); out.append(im)
    im = new(16, 16); [ball(im, x, y, r, r, 'b2 b3 b4 b5') or put(im, x - 1, y - 1, 'k9') for x, y, r in ((5, 9, 3.6), (11, 5, 2.8), (11, 12, 1.8), (5, 3, 1.3))]; out.append(im)
    im = new(16, 16); rect(im, 4, 5, 8, 7, 'p0'); rect(im, 4, 9, 8, 1, 'r4'); rect(im, 2, 11, 12, 2, 'p1'); rect(im, 4, 5, 2, 6, 'p2'); rows(im, 5, 0, '.x..x.\nx....x\n..xx..\n.x..x.', {'x': 'o5'}); out.append(im)
    return [outline(i, 'p0') for i in out]

def cures():
    """16x16: ointment, blanket, sugar, pillow, needle, tea"""
    out = []
    im = new(16, 16); rect(im, 3, 7, 10, 6, 'k8'); rect(im, 3, 7, 3, 6, 'k9'); rect(im, 3, 9, 10, 2, 'g4'); rect(im, 2, 5, 12, 2, 'g3'); ball(im, 8, 4, 2.6, 1.6, 'k9'); out.append(im)
    im = new(16, 16)
    for y in range(4, 13): rect(im, 2, y, 12, 1, ('r4', 'r4', 'o5', 'b4')[y % 4])
    rect(im, 2, 4, 12, 1, 'r5'); [put(im, x, 13, 'o5') for x in range(2, 14, 2)]; out.append(im)
    im = new(16, 16); rect(im, 3, 7, 5, 5, 'k9'); rect(im, 8, 8, 5, 5, 'k8'); rect(im, 5, 3, 5, 5, 'k9'); rect(im, 3, 11, 5, 1, 'k6'); rect(im, 8, 12, 5, 1, 'k5'); rect(im, 5, 7, 5, 1, 'k6'); out.append(im)
    im = new(16, 16); ball(im, 7.5, 8.5, 6, 3.8, 'b3 b4 b5'); [put(im, x, y, 'b5') for x, y in ((1, 5), (14, 5), (1, 12), (14, 12))]; line(im, 5, 8, 10, 8, 'b3'); out.append(im)
    im = new(16, 16); line(im, 4, 12, 12, 4, 'k9'); line(im, 5, 12, 12, 5, 'k6'); ball(im, 12, 4, 2, 2, 'r4 r5'); out.append(im)
    im = new(16, 16); rect(im, 3, 7, 8, 6, 'o4'); rect(im, 3, 7, 3, 6, 'o5'); rect(im, 3, 7, 8, 1, 'g3'); rect(im, 11, 8, 2, 1, 'o4'); rect(im, 12, 9, 1, 2, 'o4'); rect(im, 11, 11, 1, 1, 'o4'); rows(im, 4, 2, '.x..x\nx..x.\n.x..x\nx..x.', {'x': 'k8'}); out.append(im)
    return [outline(i, 'p0') for i in out]
