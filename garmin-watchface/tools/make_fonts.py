"""Render the TTFs in tools/fonts to Garmin bitmap fonts, one set per screen size.

Usage: pip install pillow && python3 tools/make_fonts.py
"""
import pathlib
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = 454  # Sizes below are for this screen; it is also the default resource set.
SCREENS = [218, 240, 260, 280, 360, 390, 416, 454]
CAPS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

# face: [(resource id, ttf, size, minimum size, letter spacing, characters)]
FACES = {
    "classic": [
        ("Value", "Jost-Medium", 32, 16, 0, "0123456789-,"),
        ("Label", "Jost-Medium", 16, 9, 1, CAPS + "2"),
    ],
    "stacked": [
        ("Time", "BarlowCondensed-SemiBold", 226, 0, 0, "0123456789"),
        ("Value", "BarlowCondensed-SemiBold", 40, 19, 0, "0123456789-.k"),
        ("Label", "BarlowCondensed-Medium", 20, 11, 1.5, CAPS + "2"),
    ],
}


def render(ttf, size, spacing, chars, out, name):
    font = ImageFont.truetype(str(ROOT / "tools/fonts" / f"{ttf}.ttf"), size)
    # The line is the digit height plus equal padding, so centering text on a
    # point centers the digits on it.
    _, top, _, bottom = font.getbbox("0", anchor="ls")
    pad = max(2, round(size * 0.18))
    line = bottom - top + 2 * pad
    glyphs, x, y, row = [], 0, 0, 0
    sheet_w = 1024 if size > 120 else 256
    for c in chars:
        l, t, r, b = font.getbbox(c, anchor="ls")
        w, h = r - l, b - t
        if x + w + 1 > sheet_w:
            x, y, row = 0, y + row + 1, 0
        glyphs.append((c, x, y, w, h, l, t - top + pad, round(font.getlength(c) + spacing)))
        x += w + 1
        row = max(row, h)
    sheet = Image.new("L", (sheet_w, y + row + 1), 0)
    draw = ImageDraw.Draw(sheet)
    for c, gx, gy, w, h, l, _, _ in glyphs:
        draw.text((gx - l, gy - font.getbbox(c, anchor="ls")[1]), c, font=font, fill=255, anchor="ls")
    sheet.save(out / f"{name}.png", optimize=True)
    rows = [
        f'info face="{ttf}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',
        f"common lineHeight={line} base={line - pad} scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(glyphs)}",
    ]
    for c, gx, gy, w, h, l, yo, adv in sorted(glyphs):
        rows.append(f"char id={ord(c)} x={gx} y={gy} width={w} height={h} xoffset={l} yoffset={yo} xadvance={adv} page=0 chnl=15")
    (out / f"{name}.fnt").write_text("\n".join(rows) + "\n")


for face, fonts in FACES.items():
    for screen in SCREENS:
        folder = "resources" if screen == BASE else f"resources-round-{screen}x{screen}"
        out = ROOT / face / folder / "fonts"
        out.mkdir(parents=True, exist_ok=True)
        for name, ttf, size, minimum, spacing, chars in fonts:
            scale = screen / BASE
            render(ttf, max(minimum, round(size * scale)), spacing * scale, chars, out, name.lower())
        entries = "".join(
            f'    <font id="{f[0]}" filename="{f[0].lower()}.fnt" antialias="true"/>\n' for f in fonts)
        (out / "fonts.xml").write_text(f"<fonts>\n{entries}</fonts>\n")
