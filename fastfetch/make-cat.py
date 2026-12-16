#!/usr/bin/env python3
# Renders the bar's cat (the Waycat font, frames A-E, as in quickshell/CpuCat.qml)
# for fastfetch: cat-run.gif, the running loop at the bar's idle speed (0.22 s a
# frame), and cat.png, frame A, the still logo for plain `fastfetch` runs.
# Sized for 30x9 kitty cells of 9x20 px. Run: python3 make-cat.py
import os
from PIL import Image, ImageDraw, ImageFont

here = os.path.dirname(os.path.abspath(__file__))
font = ImageFont.truetype(os.path.expanduser("~/.local/share/fonts/Waycat.ttf"), 400)
W, H = 270, 180
MAUVE = "#cba6f7"

big = []
for c in "ABCDE":
    im = Image.new("RGBA", (1200, 800), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((50, 50), c, font=font, fill=MAUVE)
    big.append(im)
# one box around all frames, so the cat doesn't jump between them
boxes = [im.getbbox() for im in big]
box = (min(b[0] for b in boxes), min(b[1] for b in boxes),
       max(b[2] for b in boxes), max(b[3] for b in boxes))
frames = []
for im in big:
    im = im.crop(box)
    s = min(W / im.width, H / im.height) * 0.96
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(im, (0, (H - im.height) // 2))
    frames.append(out)

frames[0].save(os.path.join(here, "cat.png"))
# GIF transparency is on/off, so cut the soft edge at a threshold
gif = []
for f in frames:
    mask = f.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    g = Image.new("RGBA", f.size, (0, 0, 0, 0))
    g.paste(f.convert("RGB"), mask=mask)
    gif.append(g)
gif[0].save(os.path.join(here, "cat-run.gif"), save_all=True, append_images=gif[1:],
            duration=220, loop=0, disposal=2, transparency=0)
