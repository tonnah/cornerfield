"""python preview.py out.png zoom a.png b.png ...   pictures under each other, enlarged, for looking at"""
import sys
from PIL import Image
out, z, files = sys.argv[1], int(sys.argv[2]), [Image.open(f).convert('RGBA') for f in sys.argv[3:]]
s = Image.new('RGBA', (max(f.width for f in files), sum(f.height + 2 for f in files)), (96, 58, 52, 255)); y = 0
for f in files: s.alpha_composite(f, (0, y)); y += f.height + 2
s.resize((s.width * z, s.height * z), 0).save(out)
