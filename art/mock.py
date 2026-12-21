"""python mock.py out.png   the farm put together without the game, for judging the pictures"""
import sys
from kit import *
A = lambda n, w, f=0: (lambda i: i.crop((w * f, 0, w * f + w, i.height)))(Image.open(f'../assets/{n}.png').convert('RGBA'))
im = new(240, 176)
over(im, A('island', 240)); over(im, A('mill', 56, 2), 182, 22); over(im, A('tree', 64), 0, 18)
names = [f.__name__ for f in __import__('crops').CROPS]
for i in range(15):
    x, y = 62 + i % 5 * 24, 90 + i // 5 * 17
    if i < 12:
        over(im, A('bed', 24, i % 5 * 2 + i % 2), x, y)
        if i % 3 < 2: over(im, A(('mulch', 'compost')[i % 3], 24, 2), x, y)
        over(im, A(names[i % 8], 24, 4 if i < 8 else 2), x, y - 17)
    else: over(im, A('wild', 24, i % 3), x, y - 9)
over(im, A('stall', 50), 188, 96); over(im, A('sprinkler', 11), 81, 96); over(im, A('hen', 16), 46, 130); over(im, A('cloud', 72), 90, 0)
bg = Image.new('RGBA', im.size, (70, 90, 120, 255)); bg.alpha_composite(im); bg.resize((960, 704), 0).save(sys.argv[1])
