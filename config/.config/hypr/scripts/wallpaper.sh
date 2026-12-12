#!/usr/bin/env bash
# Set the Hyprland wallpaper (hyprpaper) from a chosen image.
#
# Usage:
#   wallpaper.sh [image]
# With no argument it opens a GTK file chooser in ~/Pictures/Wallpapers.
#
# The image is copied to a stable path (~/.config/background) so hyprpaper,
# hyprlock and the dotfiles all keep pointing at the same file. hyprpaper
# 0.8.x replaced its IPC with a new binary protocol and `hyprctl hyprpaper
# wallpaper` silently no-ops, so the reliable way to apply is to restart the
# daemon: hyprpaper.conf points at ~/.config/background and is re-read at
# startup.
set -euo pipefail

bg="$HOME/.config/background"
default_dir="$HOME/Pictures/Wallpapers"
[[ -d "$default_dir" ]] || default_dir="$HOME/Pictures"

if [[ $# -ge 1 ]]; then
    img="$1"
else
    img="$(zenity --file-selection --title="Choose wallpaper" \
        --filename="$default_dir/" \
        --file-filter='Images | *.png *.jpg *.jpeg *.webp *.bmp *.gif' 2>/dev/null)" || exit 0
fi

[[ -f "$img" ]] || { notify-send -a Wallpaper "Wallpaper" "File not found: $img"; exit 1; }

if [[ "$(readlink -f -- "$img")" != "$(readlink -f -- "$bg")" ]]; then
    cp -f -- "$img" "$bg"
fi

apply_wallpaper() {
    # Try the IPC first (works on older hyprpaper); ignore failure.
    hyprctl hyprpaper wallpaper ",$bg" >/dev/null 2>&1 || true

    # hyprpaper 0.8.x: restart so it re-reads hyprpaper.conf and the new file.
    if command -v hyprpaper >/dev/null 2>&1; then
        pkill -x hyprpaper >/dev/null 2>&1 || true
        for _ in $(seq 1 40); do
            pgrep -x hyprpaper >/dev/null 2>&1 || break
            sleep 0.05
        done
        setsid hyprpaper >/dev/null 2>&1 </dev/null &
        # Give it a moment to draw, then nudge Hyprland to repaint.
        sleep 0.6
        hyprctl dispatch force_render >/dev/null 2>&1 || true
    fi
}

apply_wallpaper

# Keep GNOME's setting in sync for the GNOME session, when dconf is available.
if command -v dconf >/dev/null 2>&1; then
    dconf write /org/gnome/desktop/background/picture-uri "'file://$bg'" 2>/dev/null || true
    dconf write /org/gnome/desktop/background/picture-uri-dark "'file://$bg'" 2>/dev/null || true
fi

notify-send -a Wallpaper "Wallpaper updated" "$(basename -- "$img")"
