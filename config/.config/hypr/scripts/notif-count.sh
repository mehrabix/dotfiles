#!/usr/bin/env bash
# Prints a notification glyph + count for the Waybar custom module.
# Always emit non-empty JSON so Waybar keeps the module visible and fixed-width;
# hiding it when the count is 0 shifted every module to its right (and the
# centered media widget) whenever a notification appeared or was dismissed.
count="$(swaync-client -c 2>/dev/null || echo 0)"
case "$count" in
    ''|*[!0-9]*) count=0 ;;
esac
if [ "$count" -gt 0 ]; then
    printf '{"text":"󰂚 %s","class":"active"}\n' "$count"
else
    printf '{"text":"󰂚","class":"none"}\n'
fi
