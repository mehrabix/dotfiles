#!/usr/bin/env bash
# Set the Hyprland wallpaper (hyprpaper) from a chosen image or a group.
#
# Usage:
#   wallpaper.sh [image]        set a specific image
#   wallpaper.sh                open a picker in ~/Pictures/Wallpapers
#   wallpaper.sh --random [dir] pick a random image from a group
#                               (default: ~/Pictures/Wallpapers/Ryoko)
#
# The image is copied to a stable path (~/.config/background) so hyprpaper,
# hyprlock and the dotfiles all keep pointing at the same file. hyprpaper
# 0.8.x replaced its IPC with a new binary protocol and `hyprctl hyprpaper
# wallpaper` silently no-ops, so the reliable way to apply is to restart the
# daemon: hyprpaper.conf points at ~/.config/background and is re-read at
# startup.
set -euo pipefail

bg="$HOME/.config/background"
pick_dir="$HOME/Pictures/Wallpapers"
group_dir="$HOME/Pictures/Wallpapers/Ryoko"

img=""
case "${1:-}" in
    --random)
        dir="${2:-$group_dir}"
        mapfile -t files < <(
            find "$dir" -maxdepth 1 -type f \
                \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
                   -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.gif' \) \
                2>/dev/null
        )
        if [[ ${#files[@]} -eq 0 ]]; then
            notify-send -a Wallpaper "Wallpaper" "No images in $dir"
            exit 1
        fi
        img="${files[RANDOM % ${#files[@]}]}"
        ;;
    --random=*)
        dir="${1#*=}"
        mapfile -t files < <(
            find "$dir" -maxdepth 1 -type f \
                \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
                   -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.gif' \) \
                2>/dev/null
        )
        if [[ ${#files[@]} -eq 0 ]]; then
            notify-send -a Wallpaper "Wallpaper" "No images in $dir"
            exit 1
        fi
        img="${files[RANDOM % ${#files[@]}]}"
        ;;
    --help|-h)
        sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
        exit 0
        ;;
    "")
        img="$(zenity --file-selection --title="Choose wallpaper" \
            --filename="$pick_dir/" \
            --file-filter='Images | *.png *.jpg *.jpeg *.webp *.bmp *.gif' 2>/dev/null)" || exit 0
        ;;
    *)
        img="$1"
        ;;
esac

[[ -n "$img" && -f "$img" ]] || { notify-send -a Wallpaper "Wallpaper" "File not found: $img"; exit 1; }

if [[ "$(readlink -f -- "$img")" != "$(readlink -f -- "$bg")" ]]; then
    cp -f -- "$img" "$bg"
fi

ensure_hypr_env() {
    # Portal/D-Bus/systemd services can outlive a Hyprland restart and carry a
    # stale HYPRLAND_INSTANCE_SIGNATURE (or no WAYLAND_DISPLAY at all). Discover
    # the live instance instead of trusting the inherited environment.
    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

    if [[ -z "${WAYLAND_DISPLAY:-}" || ! -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]]; then
        local sock
        for sock in "$XDG_RUNTIME_DIR"/wayland-*; do
            [[ -S "$sock" ]] || continue
            export WAYLAND_DISPLAY="$(basename -- "$sock")"
            break
        done
    fi

    if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && hyprctl version >/dev/null 2>&1; then
        return 0
    fi

    local dir sig
    for dir in "$XDG_RUNTIME_DIR"/hypr/*; do
        [[ -d "$dir" ]] || continue
        sig="$(basename -- "$dir")"
        if HYPRLAND_INSTANCE_SIGNATURE="$sig" hyprctl version >/dev/null 2>&1; then
            export HYPRLAND_INSTANCE_SIGNATURE="$sig"
            return 0
        fi
    done
    return 1
}

apply_wallpaper() {
    # Only touch Hyprland/hyprpaper when a Hyprland session is actually running
    # (this script can also be triggered from GNOME via the dconf watcher/portal).
    ensure_hypr_env || return 0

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
        sleep 0.6
    fi
}

apply_wallpaper

# Keep GNOME's setting in sync for the GNOME session / dconf watcher.
if command -v dconf >/dev/null 2>&1; then
    dconf write /org/gnome/desktop/background/picture-uri "'file://$bg'" 2>/dev/null || true
    dconf write /org/gnome/desktop/background/picture-uri-dark "'file://$bg'" 2>/dev/null || true
fi

notify-send -a Wallpaper "Wallpaper updated" "$(basename -- "$img")"
