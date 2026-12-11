#!/usr/bin/env bash
# Keybind cheatsheet: reads the live Hyprland binds and shows them in wofi.
set -euo pipefail

hyprctl binds -j | python3 -c '
import json, sys

MODS = [(1, "SHIFT"), (4, "CTRL"), (8, "ALT"), (64, "SUPER")]
KEYS = {
    "Return": "Enter", "Escape": "Esc", "grave": "`", "slash": "/",
    "comma": ",", "period": ".", "bracketleft": "[", "bracketright": "]",
    "mouse_down": "Scroll down", "mouse_up": "Scroll up",
    "mouse:272": "Left click", "mouse:273": "Right click",
}

rows = []
seen = set()
for b in json.load(sys.stdin):
    desc = b.get("description") or ""
    if not desc:
        continue
    mods = [name for bit, name in MODS if b.get("modmask", 0) & bit]
    key = KEYS.get(b.get("key", ""), b.get("key", ""))
    combo = " + ".join(mods + [key]) if key else " + ".join(mods)
    if (combo, desc) in seen:
        continue
    seen.add((combo, desc))
    rows.append((combo, desc))

rows.sort(key=lambda r: (r[0].replace("SUPER", "0"), r[1]))
width = max((len(c) for c, _ in rows), default=0)
for combo, desc in rows:
    print(f"{combo.ljust(width)}    {desc}")
' | wofi --dmenu --prompt "  Keybinds" --width 760 --height 620 --cache-file /dev/null >/dev/null
