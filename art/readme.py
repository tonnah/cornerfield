"""python art/readme.py   takes the pictures of README.md from a hidden game and puts them in docs/ (needs Pillow)"""
import os, subprocess, sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS, DOCS = os.path.join(ROOT, ".live", "shots"), os.path.join(ROOT, "docs")
INK, CREAM, GOLD = (34, 24, 42, 255), (246, 232, 203, 255), (232, 172, 84, 255)
FRAMES = 48  # of the banner: one day
LETTERS = {
    "C": "01110 11011 11000 11000 11000 11011 01110", "o": "00000 00000 01110 11011 11011 11011 01110",
    "r": "0000 0000 1011 1110 1100 1100 1100", "n": "00000 00000 11110 11011 11011 11011 11011",
    "e": "00000 00000 01110 11011 11111 11000 01111", "f": "0111 1100 1100 1111 1100 1100 1100",
    "i": "11 00 11 11 11 11 11", "l": "11 11 11 11 11 11 11", "d": "00011 00011 01111 11011 11011 11011 01111",
}
DIGITS = {"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001",
          "5": "111100111001111", "6": "111100111101111", "7": "111001001001001", "8": "111101111101111", "9": "111101111001111", ":": "000010000010000"}


def drive(*says):
    subprocess.run([sys.executable, os.path.join(ROOT, "../goomengine/tools/drive.py"), *says], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)


def shot(name): return Image.open(os.path.join(SHOTS, name + ".png")).convert("RGBA")


def sky(w, h, top, low, bands=9):
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    for b in range(bands):
        c = tuple(round(top[i] + (low[i] - top[i]) * b / (bands - 1)) for i in range(3))
        d.rectangle((0, h * b // bands, w, h), fill=c + (255,))
    return im


def framed(im, zoom=3, corner=4):  # round in steps, like everything else
    for y in range(corner):
        n = corner - y - (y > 0)
        for x in range(max(n, 0)):
            for p in ((x, y), (im.width - 1 - x, y), (x, im.height - 1 - y), (im.width - 1 - x, im.height - 1 - y)): im.putpixel(p, (0, 0, 0, 0))
    return im.resize((im.width * zoom, im.height * zoom), 0)


def title(im, text, x, y, z):
    d, cells = ImageDraw.Draw(im), []
    for ch in text:
        rows = LETTERS[ch].split()
        cells += [(x + i * z, y + j * z, j) for j, r in enumerate(rows) for i, on in enumerate(r) if on == "1"]
        x += (len(rows[0]) + 1) * z
    for a, b, _ in cells: d.rectangle((a - 2, b - 2, a + z + 1, b + z + 3), fill=INK)
    for a, b, j in cells: d.rectangle((a, b, a + z - 1, b + z - 1), fill=CREAM if j < 5 else GOLD)


def clock(d, x, y, text):
    for ch in text:
        for i, on in enumerate(DIGITS[ch]):
            if on == "1": d.point((x + i % 3, y + i // 3), fill=CREAM)
        x += 4


def banner():
    says = ["stage grown", "mouse 0 0", "set hour 6", "wait 90"]
    for i in range(FRAMES): says += [f"set hour {(6 + i * 24 / FRAMES) % 24}", "wait 4", f"shot day{i:02}"]
    drive(*says)
    w, h, bar = 480, 214, 14
    back = sky(w, h, (38, 45, 84), (214, 128, 122), 12)
    d = ImageDraw.Draw(back)
    for k, (c, base, tall) in enumerate((((84, 66, 112), 150, 34), ((56, 50, 92), 172, 26))):  # hills on a wallpaper
        for x in range(w):
            y = base - tall * (1 - ((x - 150 - k * 190) / (230 + k * 40)) ** 2)
            d.line((x, y, x, h), fill=c + (255,))
    for x, y in ((22, 18), (70, 40), (131, 14), (190, 34), (238, 12), (300, 26), (420, 10), (458, 38)): d.point((x, y), fill=CREAM)
    title(back, "Cornerfield", 18, 74, 3)
    goods = Image.open(os.path.join(ROOT, "assets", "produce.png")).convert("RGBA")
    n = goods.width // goods.height
    for i in range(min(n, 8)): back.alpha_composite(goods.crop((i * goods.height, 0, (i + 1) * goods.height, goods.height)), (22 + i * 23, 108))
    d.rectangle((0, h - bar, w, h), fill=(24, 22, 40, 255))
    d.line((0, h - bar, w, h - bar), fill=(62, 58, 92, 255))
    for i, c in enumerate(((92, 158, 214), (232, 172, 84), (122, 176, 92), (206, 98, 92))): d.rectangle((7 + i * 12, h - 10, 13 + i * 12, h - 4), fill=c + (255,))
    frames = []
    for i in range(FRAMES):
        im = back.copy()
        s = shot(f"day{i:02}")
        im.alpha_composite(s, (w - s.width - 2, h - bar - s.height))
        hour = (6 + i * 24 / FRAMES) % 24
        clock(ImageDraw.Draw(im), w - 26, h - 9, f"{int(hour):02}:{int(hour % 1 * 60):02}")
        frames.append(im.convert("RGB"))
    some = Image.new("RGB", (w, h * 6))
    for k in range(6): some.paste(frames[k * FRAMES // 6], (0, h * k))
    pal = some.quantize(255, dither=0)
    frames = [f.quantize(palette=pal, dither=0).resize((w * 2, h * 2), 0) for f in frames]
    frames[0].save(os.path.join(DOCS, "banner.gif"), save_all=True, append_images=frames[1:], duration=130, loop=0, optimize=False)


def cards():
    drive("stage pasture.all", "mouse 0 0", "wait 100", "shot pasture", "stage town", "wait 60", "shot town",
          "stage snow", "wait 200", "shot snow", "stage night", "wait 60", "shot night", "set farm.parts 7", "wait 5", "shot rocket")
    day, dusk, grey = ((92, 150, 196), (178, 212, 214)), ((22, 26, 58), (62, 58, 104)), ((92, 104, 132), (158, 172, 190))
    for name, (top, low) in {"pasture": day, "town": day, "snow": grey, "night": dusk}.items():
        s = shot(name)
        im = sky(s.width + 8, s.height + 6, top, low)
        im.alpha_composite(s, (4, 2))
        framed(im).save(os.path.join(DOCS, name + ".png"), optimize=True)
    s = shot("rocket")  # and no more than that
    im = sky(s.width, s.height, *dusk)
    im.alpha_composite(s)
    framed(im.crop((0, 4, s.width, 84)), 4).save(os.path.join(DOCS, "rocket.png"), optimize=True)


if __name__ == "__main__":
    banner()
    cards()
