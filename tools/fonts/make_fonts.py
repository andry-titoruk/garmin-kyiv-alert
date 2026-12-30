"""Генерує растрові шрифти BMFont із Roboto Condensed (ліцензія у LICENSE.txt)."""
import sys, os
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
src, out = sys.argv[1], sys.argv[2]
UA = "АБВГҐДЕЄЖЗИІЇЙКЛМНОПРСТУФХЦЧШЩЬЮЯабвгґдеєжзиіїйклмнопрстуфхцчшщьюя"
LAT = "abcdefghijklmnopqrstuvwxyzFPV"
SETS = {"time": (118, "700", "0123456789:"), "mid": (58, "700", "0123456789:"),
        "text": (30, "700", UA + LAT + "0123456789:.,-%?×’ "), "small": (24, "600", UA + LAT + "0123456789:.,-%?×’ ")}
def load(sub, w, size):
    p = f"/tmp/{sub}-{w}.ttf"
    if not os.path.exists(p):
        f = TTFont(f"{src}/roboto-condensed-{sub}-{w}-normal.woff2"); f.flavor = None; f.save(p)
    return ImageFont.truetype(p, size), set(TTFont(p).getBestCmap())
for name, (size, w, chars) in SETS.items():
    fonts = [load(s, w, size) for s in ("latin", "cyrillic", "cyrillic-ext")]
    asc, desc = fonts[0][0].getmetrics(); lh = asc + desc
    W = 512; x = y = 1; glyphs = []; img = Image.new("L", (W, 1024), 0); d = ImageDraw.Draw(img)
    digits = max(fonts[0][0].getlength(c) for c in "0123456789")
    for c in sorted(set(chars)):
        f = next((f for f, m in fonts if ord(c) in m), None)
        if f is None: sys.exit("no glyph " + c)
        l, t, r, b = f.getbbox(c); adv = f.getlength(c); gw, gh = r - l, b - t
        off = l
        if name in ("time", "mid") and c.isdigit(): off = l + (digits - adv) / 2; adv = digits
        if x + gw + 1 > W: x = 1; y += lh + 1
        d.text((x - l, y - t), c, font=f, fill=255)
        glyphs.append((ord(c), x, y, gw, gh, round(off), t, round(adv))); x += gw + 2
    H = y + lh + 1; img = img.crop((0, 0, W, H)); img.save(f"{out}/{name}.png")
    with open(f"{out}/{name}.fnt", "w") as o:
        o.write(f'info face="RobotoCondensed" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0\n')
        o.write(f'common lineHeight={lh} base={asc} scaleW={W} scaleH={H} pages=1 packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0\npage id=0 file="{name}.png"\nchars count={len(glyphs)}\n')
        for g in glyphs: o.write("char id=%d x=%d y=%d width=%d height=%d xoffset=%d yoffset=%d xadvance=%d page=0 chnl=15\n" % g)
    print(name, lh, H, len(glyphs))
