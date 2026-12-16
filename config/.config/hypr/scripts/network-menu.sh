#!/usr/bin/env bash
# Wi-Fi menu for the Waybar network module (wofi + nmcli).
set -u

notify() { notify-send -a "Wi-Fi" "$1" "${2:-}" 2>/dev/null || true; }

iface="$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="wifi"{print $1; exit}')"
if [[ -z "$iface" ]]; then
    notify "Wi-Fi" "No Wi-Fi device found"
    exit 0
fi

radio="$(nmcli radio wifi 2>/dev/null)"
active_ssid="$(nmcli -t -f IN-USE,SSID device wifi list --rescan no 2>/dev/null |
    awk -F: '$1=="*"{sub(/^[^:]*:/,""); print; exit}' | sed 's/\\:/:/g')"

declare -a labels=() types=() args=() secs=()

add_item() {
    labels+=("$(( ${#labels[@]} + 1 )). $1")
    types+=("$2")
    args+=("${3:-}")
    secs+=("${4:-}")
}

if [[ "$radio" == "enabled" ]]; then
    add_item "Turn Wi-Fi off" radio off
else
    add_item "Turn Wi-Fi on" radio on
fi

if [[ -n "$active_ssid" ]]; then
    add_item "Disconnect from $active_ssid" disconnect "$iface"
fi

if [[ "$radio" == "enabled" ]]; then
    declare -A seen=()
    while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        security="${line##*:}"
        line="${line%:*}"
        signal="${line##*:}"
        line="${line%:*}"
        ssid="${line#*:}"
        ssid="${ssid//\\:/:}"
        [[ -n "$ssid" && "$ssid" != "--" ]] || continue
        [[ -n "${seen[$ssid]:-}" ]] && continue
        seen["$ssid"]=1
        [[ "$ssid" == "$active_ssid" ]] && continue
        [[ -n "$security" && "$security" != "--" ]] || security="open"
        add_item "$ssid  (${signal}% · ${security})" connect "$ssid" "$security"
    done < <(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan auto 2>/dev/null |
        awk -F: '{ print $(NF-1) "|" $0 }' | sort -t'|' -k1,1nr | cut -d'|' -f2-)
fi

if (( ${#labels[@]} == 0 )); then
    notify "Wi-Fi" "No networks found"
    exit 0
fi

choice="$(printf '%s\n' "${labels[@]}" |
    wofi --dmenu --prompt "Wi-Fi" --width 420 --lines 12)" || exit 0
[[ -n "$choice" ]] || exit 0

idx="${choice%%.*}"
idx=$(( idx - 1 ))
[[ $idx -ge 0 && $idx -lt ${#labels[@]} ]] || exit 0

action="${types[$idx]}"
arg="${args[$idx]}"
sec="${secs[$idx]}"

case "$action" in
    radio)
        if [[ "$arg" == "on" ]]; then
            nmcli radio wifi on && notify "Wi-Fi" "Turned on"
        else
            nmcli radio wifi off && notify "Wi-Fi" "Turned off"
        fi
        ;;
    disconnect)
        if nmcli device disconnect "$arg" >/dev/null 2>&1; then
            notify "Wi-Fi" "Disconnected"
        else
            notify "Wi-Fi" "Failed to disconnect"
        fi
        ;;
    connect)
        err="$(mktemp)"
        if nmcli device wifi connect "$arg" ifname "$iface" >"$err" 2>&1; then
            notify "Wi-Fi" "Connected to $arg"
            rm -f "$err"
            exit 0
        fi
        if [[ -n "$sec" && "$sec" != "open" ]]; then
            password="$(printf '' |
                wofi --dmenu --password --prompt "Password for $arg" --width 420)" || true
            if [[ -n "$password" ]]; then
                if nmcli device wifi connect "$arg" password "$password" ifname "$iface" >"$err" 2>&1; then
                    notify "Wi-Fi" "Connected to $arg"
                    rm -f "$err"
                    exit 0
                fi
            else
                rm -f "$err"
                exit 0
            fi
        fi
        notify "Wi-Fi" "Could not connect to $arg: $(tr '\n' ' ' <"$err")"
        rm -f "$err"
        ;;
esac
