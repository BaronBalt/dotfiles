#!/usr/bin/env python3
# Makes the SDDM theme in build/, with the blurred wallpaper and the cat's font. Run by install.sh; needs python-pillow.
import os, shutil, sys
from PIL import Image, ImageEnhance, ImageFilter

here = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.expanduser("~/.local/share/fonts/Waycat.ttf")
WALL = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/Pictures/Wallpapers/walle.jpg")

out = os.path.join(here, "build")
shutil.rmtree(out, ignore_errors=True)
sddm = shutil.copytree(os.path.join(here, "sddm"), os.path.join(out, "waycat-mocha"))

# ── SDDM: hyprlock's background (blur, brightness 0.6), done ahead of time ──
im = Image.open(WALL).convert("RGB")
im.thumbnail((2560, 2560))
im = ImageEnhance.Brightness(im.filter(ImageFilter.GaussianBlur(28))).enhance(0.6)
im.save(os.path.join(sddm, "background.jpg"), quality=95, subsampling=0)
shutil.copy(FONT, os.path.join(sddm, "Waycat.ttf"))

print("built", out)
