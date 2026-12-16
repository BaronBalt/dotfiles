#!/usr/bin/env python3
# Draws cat.png (the fastfetch logo) from the pixel grid in cat.txt.
# Edit cat.txt, then run: python3 make-cat.py
#   O outline  M body  C chest  P inner ear  L cheeks  N nose  D eyes/mouth  W eye shine
import os
from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))
pal = {"O": "#7f5fb0", "M": "#cba6f7", "C": "#e8dafc", "P": "#f5c2e7",
       "L": "#f5c2e7", "N": "#f38ba8", "D": "#11111b", "W": "#ffffff"}
rows = open(os.path.join(here, "cat.txt")).read().splitlines()
w = max(map(len, rows))
im = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
for y, r in enumerate(rows):
    for x, c in enumerate(r):
        if c in pal:
            im.putpixel((x, y), tuple(int(pal[c][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
im = im.crop(im.getbbox())
im.resize((im.width * 16, im.height * 16), Image.NEAREST).save(os.path.join(here, "cat.png"))
