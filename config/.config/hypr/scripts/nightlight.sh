#!/usr/bin/env bash
# Toggle hyprsunset (night light) with an on-screen toast.
set -euo pipefail

toast() {
    if command -v swayosd-client >/dev/null 2>&1; then
        swayosd-client --custom-message "$1" --custom-icon "$2" >/dev/null 2>&1 || true
    fi
}

if pgrep -x hyprsunset >/dev/null 2>&1; then
    pkill -x hyprsunset
    toast "Night light off" "display-brightness-symbolic"
else
    hyprsunset -t 4500 >/dev/null 2>&1 &
    toast "Night light on" "display-brightness-symbolic"
fi
