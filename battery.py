#!/usr/bin/python -I
"""Read Logitech peripherals locally. Hardware identifiers never leave this process."""
import json
import logging
import re
import sys

logging.disable(logging.WARNING)

KINDS = {5: "mouse", 6: "keyboard"}
# UPower coarse levels and Solaar's BatteryLevelApproximation are categories.
UP_LEVELS = {3: "lowLevel", 4: "critical", 6: "normal", 7: "high", 8: "full"}
SOL_LEVELS = {"EMPTY": "empty", "CRITICAL": "critical", "LOW": "lowLevel",
              "GOOD": "normal", "FULL": "full"}
BRAND = re.compile(r"\blogi(?:tech)?\b", re.I)
MX = re.compile(r"\bmx (keys|mechanical|master|anywhere|vertical|ergo|creative)\b", re.I)


def normalize(value):
    return re.sub(r"[^a-z0-9]", "", str(value or "").lower())


def reading(kind, name, percent, coarse, charging, full, serial):
    if kind not in KINDS.values():
        return None
    if coarse:
        percent = None
    elif isinstance(percent, (float, int)) and 0 <= percent <= 100:
        percent = round(percent)
    else:
        return None
    return dict(kind=kind, name=str(name or "").strip(), level=percent,
                coarse=coarse, charging=charging, full=full, serial=normalize(serial))


def solaar_reading(dev, serial=None):
    if not dev or not dev.online:
        return None
    kind = str(dev.kind)
    if kind not in KINDS.values():
        return None
    bat = dev.battery()
    if not bat:
        return None
    state = getattr(bat.status, "name", "")
    if state == "OFFLINE":
        return None
    coarse = SOL_LEVELS.get(getattr(bat.level, "name", ""))
    return reading(kind, dev.name, bat.level, coarse,
                   state in ("RECHARGING", "SLOW_RECHARGE", "ALMOST_FULL"),
                   state == "FULL", serial or dev.serial)


def solaar_devices():
    from logitech_receiver import base, device, receiver
    for info in base.receivers_and_devices():
        obj = None
        try:
            direct = info.isDevice
            obj = (device.create_device if direct else receiver.create_receiver)(base, info)
            if obj is None:
                continue
            if direct and not obj.online:
                obj.ping()
            for dev in [obj] if direct else obj:
                try:
                    row = solaar_reading(dev, info.serial if direct else None)
                    if row:
                        yield row
                except Exception:
                    # A sleeping peripheral must not hide the remaining devices.
                    continue
        except Exception:
            continue
        finally:
            if obj is not None:
                obj.close()


def upower_reading(props):
    if not props.get("IsPresent", False):
        return None
    name = props.get("Model", "").strip()
    vendor = props.get("Vendor", "")
    kind = KINDS.get(props.get("Type"))
    if not kind or not (BRAND.search(vendor) or BRAND.search(name) or MX.search(name)):
        return None
    state = props.get("State")
    coarse = UP_LEVELS.get(props.get("BatteryLevel"))
    return reading(kind, name, props.get("Percentage"), coarse,
                   state == 1, state == 4, props.get("Serial"))


def upower_devices():
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
    service = "org.freedesktop.UPower"

    def call(path, interface, method, args=None):
        return bus.call_sync(service, path, interface, method, args, None,
                             Gio.DBusCallFlags.NONE, 1500, None).unpack()[0]

    for path in call("/org/freedesktop/UPower", service, "EnumerateDevices"):
        try:
            props = call(path, "org.freedesktop.DBus.Properties", "GetAll",
                         GLib.Variant("(s)", (service + ".Device",)))
            row = upower_reading(props)
            if row:
                yield row
        except GLib.Error:
            continue


def model_key(row):
    name = BRAND.sub("", row["name"])
    return normalize(re.sub(r" for business$", "", name, flags=re.I))


def merge(primary, fallback):
    # Match one-to-one across sources only. Two identical keyboards are valid.
    remaining = primary.copy()
    rows = primary.copy()
    for other in fallback:
        candidates = [r for r in remaining if r["kind"] == other["kind"]]
        match = next((r for r in candidates if r["serial"] and
                      r["serial"] == other["serial"]), None)
        if not match:
            match = next((r for r in candidates if model_key(r) and
                          model_key(r) == model_key(other) and
                          not (r["serial"] and other["serial"])), None)
        if not match:
            rows.append(other)
            continue
        remaining.remove(match)
        if match["coarse"] and other["level"] is not None:
            match.update(level=other["level"], coarse=None)
        if not (match["charging"] or match["full"]):
            match.update(charging=other["charging"], full=other["full"])
    rows.sort(key=lambda r: (r["kind"], r["name"], r["serial"]))
    return [{k: v for k, v in row.items() if k != "serial"} for row in rows]


def collect(source):
    rows = []
    try:
        rows.extend(source())
    except Exception as exc:
        # Missing optional libraries and unavailable buses are independent.
        print(f"{source.__name__}: {type(exc).__name__}", file=sys.stderr)
    return rows


if __name__ == "__main__":
    print(json.dumps(merge(collect(solaar_devices), collect(upower_devices))))
