#!/usr/bin/env python3
"""Minimal org.freedesktop.impl.portal.Wallpaper backend.

xdg-desktop-portal exposes org.freedesktop.portal.Wallpaper only if some
backend implements the impl interface. Neither xdg-desktop-portal-gtk nor
xdg-desktop-portal-hyprland does, so Nautilus' "Set as Background" fails with
"UnknownMethod: No such interface org.freedesktop.portal.Wallpaper".

This backend receives the image URI from the portal and hands it to
wallpaper.sh, which applies it to Hyprland (hyprpaper).
"""
import os
import shutil
import subprocess
import sys
import urllib.parse

import gi

gi.require_version("Gio", "2.0")
gi.require_version("GLib", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

BUS_NAME = "org.freedesktop.impl.portal.Wallpaper"
OBJ_PATH = "/org/freedesktop/portal/desktop"
SCRIPT = os.path.expanduser("~/.config/hypr/scripts/wallpaper.sh")

XML = """
<node>
  <interface name="org.freedesktop.impl.portal.Wallpaper">
    <method name="SetWallpaperURI">
      <arg type="o" name="handle" direction="in"/>
      <arg type="s" name="app_id" direction="in"/>
      <arg type="s" name="parent_window" direction="in"/>
      <arg type="s" name="uri" direction="in"/>
      <arg type="a{sv}" name="options" direction="in"/>
      <arg type="u" name="response" direction="out"/>
    </method>
  </interface>
</node>
"""

NODE = Gio.DBusNodeInfo.new_for_xml(XML)
IFACE = NODE.interfaces[0]


def uri_to_path(uri: str):
    if uri.startswith("file://"):
        return urllib.parse.unquote(uri[len("file://"):])
    if uri.startswith("/"):
        return uri
    return None


def _hyprctl_ok(signature):
    env = os.environ.copy()
    env["HYPRLAND_INSTANCE_SIGNATURE"] = signature
    try:
        return subprocess.run(
            ["hyprctl", "version"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            env=env,
            timeout=2,
        ).returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False


def _ensure_hypr_env():
    runtime = os.environ.setdefault("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")

    wd = os.environ.get("WAYLAND_DISPLAY")
    if not wd or not os.path.exists(os.path.join(runtime, wd)):
        try:
            for name in sorted(os.listdir(runtime)):
                if name.startswith("wayland-") and not name.endswith(".lock") and os.path.exists(os.path.join(runtime, name)):
                    os.environ["WAYLAND_DISPLAY"] = name
                    break
        except OSError:
            pass

    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if sig and _hyprctl_ok(sig):
        return

    hypr = os.path.join(runtime, "hypr")
    try:
        dirs = sorted(d for d in os.listdir(hypr) if os.path.isdir(os.path.join(hypr, d)))
    except OSError:
        return
    for d in dirs:
        if _hyprctl_ok(d):
            os.environ["HYPRLAND_INSTANCE_SIGNATURE"] = d
            return


def on_method_call(conn, sender, path, iface_name, method, params, invocation):
    if method != "SetWallpaperURI":
        invocation.return_dbus_error(
            "org.freedesktop.DBus.Error.UnknownMethod", f"Unknown method {method}"
        )
        return

    _handle, _app_id, _parent, uri, _options = params.unpack()
    image = uri_to_path(uri)

    ok = False
    if image and os.path.isfile(image) and os.path.isfile(SCRIPT):
        _ensure_hypr_env()
        try:
            subprocess.Popen(
                [SCRIPT, image],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
                env=os.environ.copy(),
            )
            ok = True
        except OSError as exc:
            print(f"wallpaper-portal: {exc}", file=sys.stderr)

    # 0 = success, 1 = cancelled, 2 = other error
    invocation.return_value(GLib.Variant("(u)", (0 if ok else 2,)))


def on_bus_acquired(conn, _name):
    conn.register_object(OBJ_PATH, IFACE, on_method_call, None, None)


def main():
    Gio.bus_own_name(
        Gio.BusType.SESSION,
        BUS_NAME,
        Gio.BusNameOwnerFlags.NONE,
        on_bus_acquired,
        None,
        None,
    )
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
