#!/usr/bin/env python3
# Mullvad settings for the bar's VPN dropdown (MullvadPanel.qml), as JSON:
# login state (expiry and device name only, never the account number),
# the relay location constraint, lockdown / auto-connect / LAN sharing, and
# the countries and cities Mullvad has WireGuard relays in.
import json, re, subprocess

def cli(*args):
    try:
        return subprocess.run(["mullvad", *args], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""

def field(text, name):
    m = re.search(rf"^\s*{name}:\s*(.+)$", text, re.M | re.I)
    return m.group(1).strip() if m else ""

acct = cli("account", "get")
expiry = field(acct, "Expires at")
info = {
    "loggedIn": bool(expiry),
    "revoked": "revoked" in acct.lower(),
    "expiry": expiry,
    "device": field(acct, "Device name"),
}

# "Location: country se" / "city sto, se" / "hostname se-sto-wg-001, sto, se" / "any":
# the most specific part first, the country last
kind, _, rest = field(cli("relay", "get"), "Location").partition(" ")
parts = [p.strip() for p in rest.split(",") if p.strip()][::-1]  # country, city, host
info["relay"] = {"kind": kind or "any", "country": parts[0] if parts else "",
                 "city": parts[1] if len(parts) > 1 else "", "host": parts[2] if len(parts) > 2 else ""}

info["lockdown"] = cli("lockdown-mode", "get").strip().endswith("on")
info["autoConnect"] = cli("auto-connect", "get").strip().endswith("on")
info["lan"] = cli("lan", "get").strip().endswith("allow")

countries = []
for line in cli("relay", "list").splitlines():
    if m := re.match(r"^(\S.*) \((\w+)\)$", line):
        countries.append({"name": m.group(1), "code": m.group(2), "cities": [], "relays": 0})
    elif (m := re.match(r"^\t(\S.*) \((\w+)\) @", line)) and countries:
        countries[-1]["cities"].append({"name": m.group(1), "code": m.group(2)})
    elif line.startswith("\t\t") and countries:
        countries[-1]["relays"] += 1
info["countries"] = countries

print(json.dumps(info))
