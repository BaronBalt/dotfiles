#!/usr/bin/env python3
# Builds quickshell/emoji.json for the launcher's Emoji mode from Unicode's
# emoji-test.txt: every fully-qualified emoji (no skin-tone variants) in the
# order and groups of an emoji keyboard, with gemoji shortcodes (bundled with
# VSCodium; MIT) as extra search words.
#   python3 scripts/make-emoji.py [emoji-test.txt]
# Without a path it downloads https://unicode.org/Public/emoji/latest/emoji-test.txt.
import json, os, re, sys, urllib.request

here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GEMOJI = "/usr/share/vscodium/resources/app/extensions/git/resources/emojis.json"
URL = "https://unicode.org/Public/emoji/latest/emoji-test.txt"
VS16 = "\ufe0f"  # emoji presentation selector

if len(sys.argv) > 1:
    text = open(sys.argv[1], encoding="utf-8").read()
else:
    text = urllib.request.urlopen(URL).read().decode("utf-8")

# Unicode group -> launcher category (People goes in with Smileys, like on a phone)
CATS = {
    "Smileys & Emotion": "smileys", "People & Body": "smileys",
    "Animals & Nature": "animals", "Food & Drink": "food", "Activities": "activities",
    "Travel & Places": "travel", "Objects": "objects", "Symbols": "symbols", "Flags": "flags",
}
# Also like a phone: hearts and the emotion symbols (100, anger, zzz, speech
# bubbles...) open Symbols, though Unicode files them under Smileys & Emotion;
# except the kiss mark (stays with the faces) and the love letter (an object).
TO_SYMBOLS = {"heart", "emotion"}
STAY = {"\U0001F48B": "smileys", "\U0001F48C": "objects"}

codes = {}  # emoji without VS16 -> [shortcodes]
if os.path.exists(GEMOJI):
    for code, e in json.load(open(GEMOJI)).items():
        codes.setdefault(e.replace(VS16, ""), []).append(code)

TONES = set(range(0x1F3FB, 0x1F400))
out, to_symbols, to_objects = [], [], []
group = sub = None
for line in text.splitlines():
    if line.startswith("# group:"):
        group = CATS.get(line.split(":", 1)[1].strip())
        continue
    if line.startswith("# subgroup:"):
        sub = line.split(":", 1)[1].strip()
        continue
    m = re.match(r"^([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E[\d.]+ (.+)$", line)
    if not m or not group:
        continue
    cps = [int(c, 16) for c in m.group(1).split()]
    if TONES & set(cps):
        continue
    e = "".join(map(chr, cps))
    cat = STAY.get(e, "symbols" if sub in TO_SYMBOLS else group)
    x = {"e": e, "n": m.group(3), "c": cat}
    a = codes.get(e.replace(VS16, ""))
    if a:
        x["a"] = a
    if cat == group:
        out.append(x)
    else:
        (to_symbols if cat == "symbols" else to_objects).append(x)

# moved hearts and emotion open Symbols; the love letter ends Objects
i = next(i for i, y in enumerate(out) if y["c"] == "symbols")
out[i:i] = to_symbols
i = max(i for i, y in enumerate(out) if y["c"] == "objects") + 1
out[i:i] = to_objects

json.dump(out, open(os.path.join(here, "emoji.json"), "w"), ensure_ascii=False, separators=(",", ":"))
print(len(out), "emoji")
