#!/usr/bin/env python3
# Builds quickshell/emoji.json for the launcher's Emoji mode: every emoji in
# GitHub's gemoji shortcode list (bundled with VSCodium; MIT licensed), named by
# its Unicode name where there is one, plus its shortcodes (a).
# Run again to refresh: python3 scripts/make-emoji.py
import json, os, unicodedata

SRC = "/usr/share/vscodium/resources/app/extensions/git/resources/emojis.json"
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

codes = json.load(open(SRC))            # shortcode -> emoji
by_emoji = {}
for code, e in codes.items():
    by_emoji.setdefault(e, []).append(code)

def flag_country(e):
    return len(e) == 2 and all(0x1F1E6 <= ord(c) <= 0x1F1FF for c in e)

out = []
for e, aliases in by_emoji.items():
    base = e.replace("️", "")
    if flag_country(e):
        name = "flag: " + aliases[0].replace("_", " ").title()
    elif len(base) == 1:
        name = unicodedata.name(base, aliases[0].replace("_", " ")).lower()
    else:
        name = aliases[0].replace("_", " ")
    out.append({"e": e, "n": name, "a": aliases})

# Unicode order (roughly the emoji keyboard order); flags last
out.sort(key=lambda x: (flag_country(x["e"]), [ord(c) for c in x["e"]]))
json.dump(out, open(os.path.join(here, "emoji.json"), "w"), ensure_ascii=False, separators=(",", ":"))
print(len(out), "emoji")
