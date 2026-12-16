#!/usr/bin/env bash
# Mirror GNOME's background setting to the Hyprland wallpaper.
#
# This makes Nautilus' "Set as Background" (or GNOME Settings > Background)
# work under Hyprland: they only write a dconf key, which hyprpaper never sees.
# We watch that key and hand the file to wallpaper.sh, which copies it to
# ~/.config/background and restarts hyprpaper.
set -uo pipefail

script="$HOME/.config/hypr/scripts/wallpaper.sh"
bg="$HOME/.config/background"

apply_uri() {
    local uri="$1" path

    [[ "$uri" == file://* ]] || return 0

    # Percent-decode the file URI (spaces, non-ASCII, ...).
    path="$(python3 -c 'import sys,urllib.parse; print(urllib.parse.unquote(sys.argv[1]))' \
        "${uri#file://}" 2>/dev/null)" || path="${uri#file://}"

    # Ignore our own write-back (wallpaper.sh points dconf at ~/.config/background)
    # to avoid a restart loop.
    [[ "$path" == "$bg" ]] && return 0
    [[ -f "$path" ]] || return 0

    # wallpaper.sh discovers the live Hyprland instance itself (the service can
    # start before Hyprland and carry stale environment).
    "$script" "$path" >/dev/null 2>&1
}

# React to changes. The whole directory is watched because dconf watch accepts
# a single path; this covers both the light and dark picture-uri keys.
stdbuf -oL dconf watch /org/gnome/desktop/background/ 2>/dev/null |
while IFS= read -r line; do
    uri="$(grep -o "file://[^']*" <<<"$line" | head -n1 || true)"
    [[ -n "$uri" ]] && apply_uri "$uri"
done
