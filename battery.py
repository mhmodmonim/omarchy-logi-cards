#!/usr/bin/python -I
"""Report one keyboard and one mouse from local Solaar receivers."""
import json
import logging

logging.disable(logging.WARNING)
from logitech_receiver import base, receiver
from logitech_receiver.common import BatteryStatus


def read_devices():
    readings = {}
    for info in base.receivers_and_devices():
        try:
            hub = receiver.create_receiver(base, info)
        except Exception:
            continue
        if not hub:
            continue
        try:
            for dev in hub:
                try:
                    if not dev or not dev.online:
                        continue
                    kind = str(dev.kind)
                    if kind not in ("keyboard", "mouse"):
                        continue
                    battery = dev.battery()
                    if not battery or battery.level is None:
                        continue
                    level = int(battery.level)
                    if 0 <= level <= 100:
                        readings[kind] = {
                            "level": level,
                            "charging": battery.status in (
                                BatteryStatus.RECHARGING,
                                BatteryStatus.ALMOST_FULL,
                                BatteryStatus.SLOW_RECHARGE,
                            ),
                            "full": battery.status == BatteryStatus.FULL,
                            "name": dev.name,
                        }
                except Exception:
                    # A sleeping or disconnected device must not hide its peers.
                    continue
        finally:
            hub.close()
    return readings


if __name__ == "__main__":
    print(json.dumps(read_devices()))
