import unittest
from types import SimpleNamespace as Obj
from unittest.mock import MagicMock, patch

import battery as reader


def up(**changes):
    values = dict(IsPresent=True, Vendor="Logitech", Type=5, Model="MX Master 4",
                  State=2, BatteryLevel=1, Percentage=35, Serial="aa:bb:cc")
    return reader.upower_reading({**values, **changes})


def fake_device(level=42, status="DISCHARGING"):
    return Obj(kind="mouse", online=True, serial="AABBCC", name="MX Master 4",
               battery=lambda: Obj(level=level, status=Obj(name=status)))


class BatteryTests(unittest.TestCase):
    def test_direct_and_receiver(self):
        direct = MagicMock()
        direct.kind, direct.name, direct.online = "keyboard", "MX Keys", True
        direct.battery.return_value = fake_device().battery()
        hub = MagicMock()
        hub.__iter__.return_value = [Obj(online=False), fake_device()]
        library = MagicMock()
        library.base.receivers_and_devices.return_value = [
            Obj(isDevice=True, serial="abc"), Obj(isDevice=False)]
        library.device.create_device.return_value = direct
        library.receiver.create_receiver.return_value = hub
        with patch.dict("sys.modules", {"logitech_receiver": library}):
            self.assertEqual([r["kind"] for r in reader.solaar_devices()], ["keyboard", "mouse"])
        direct.close.assert_called_once()
        hub.close.assert_called_once()

    def test_same_model_stays_separate(self):
        rows = reader.merge([up(), up(Serial="dd")], [up(), up(Serial="dd")])
        self.assertEqual(len(rows), 2)
        self.assertNotIn("serial", str(rows))
        self.assertEqual(len(reader.merge([up()], [up(Serial="ee")])), 2)

    def test_no_serial_match_once(self):
        self.assertEqual(len(reader.merge([up()], [up(Serial=""), up(Serial="")])), 2)

    def test_coarse_levels(self):
        row = up(BatteryLevel=3, Percentage=10)
        self.assertEqual((row["coarse"], row["level"]), ("lowLevel", None))
        dev = fake_device(Obj(name="GOOD"))
        self.assertEqual(reader.solaar_reading(dev)["coarse"], "normal")
        self.assertEqual(reader.merge([reader.solaar_reading(dev)], [up()])[0]["level"], 35)

    def test_bluetooth_fallback(self):
        row = up(Type=6, Model="MX Keys Mini", Vendor="", State=1)
        self.assertTrue(row["charging"])
        self.assertEqual(row["kind"], "keyboard")
        self.assertTrue(up(State=4)["full"])
        self.assertEqual(up(Percentage=0)["level"], 0)

    def test_exclusions(self):
        for changes in [dict(Type=2), dict(IsPresent=False), dict(Percentage=101),
                        dict(Model="Other mouse", Vendor="Other"), dict(Percentage=None)]:
            self.assertIsNone(up(**changes))
        self.assertEqual(reader.merge([], []), [])

    def test_charging(self):
        for state in ["RECHARGING", "SLOW_RECHARGE", "ALMOST_FULL"]:
            self.assertTrue(reader.solaar_reading(fake_device(status=state))["charging"])
        self.assertTrue(reader.solaar_reading(fake_device(status="FULL"))["full"])
        self.assertIsNone(reader.solaar_reading(fake_device(status="OFFLINE")))
        self.assertTrue(reader.merge([up()], [up(State=1)])[0]["charging"])
