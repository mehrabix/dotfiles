#!/usr/bin/env bash
# Set the Hyprland wallpaper (hyprpaper) from a chosen image.
#
# Usage:
#   wallpaper.sh [image]
# With no argument it opens a GTK file chooser. The image is copied to a
# stable path (~/.config/background) so hyprpaper, hyprlock and the dotfiles
# all keep pointing at the same file, then applied to every monitor.
set -euo pipefail

bg="$HOME/.config/background"

if [[ $# -ge 1 ]]; then
    img="$1"
else
    img="$(zenity --file-selection --title="Choose wallpaper" \
        --filename="$HOME/Pictures/" \
        --file-filter='Images | *.png *.jpg *.jpeg *.webp *.bmp *.gif' 2>/dev/null)" || exit 0
fi

[[ -f "$img" ]] || { notify-send -a Wallpaper "Wallpaper" "File not found: $img"; exit 1; }

if [[ "$(readlink -f -- "$img")" != "$(readlink -f -- "$bg")" ]]; then
    cp -f -- "$img" "$bg"
fi

# An empty monitor name applies the wallpaper to every output.
hyprctl hyprpaper wallpaper ",$bg" >/dev/null

# Keep GNOME's setting in sync for the GNOME session, when dconf is available.
if command -v dconf >/dev/null 2>&1; then
    dconf write /org/gnome/desktop/background/picture-uri "'file://$bg'" 2>/dev/null || true
    dconf write /org/gnome/desktop/background/picture-uri-dark "'file://$bg'" 2>/dev/null || true
fi

notify-send -a Wallpaper "Wallpaper updated" "$(basename -- "$img")"
