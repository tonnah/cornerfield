"""python sheet.py out.png zoom cols shot.png ...   the game's captures side by side on a made-up wallpaper"""
import sys
from PIL import Image
out, z, cols, fs = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4:]
W, H = 244, 180
s = Image.new('RGBA', (W * cols, H * -(-len(fs) // cols)))
for y in range(s.height):
    for x in range(s.width): s.putpixel((x, y), (60 + y % H // 4, 84 + x % W // 8, 120, 255))
for i, f in enumerate(fs): s.alpha_composite(Image.open(f).convert('RGBA'), (i % cols * W + 2, i // cols * H + 2))
s.resize((s.width * z, s.height * z), 0).convert('RGB').save(out)
