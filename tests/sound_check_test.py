"""scripts/sxm-sound-check.py: what it finds and fixes, from canned
`pactl -f json` output. Run: python3 tests/sound_check_test.py"""

import importlib.util
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location("soundcheck", os.path.join(ROOT, "scripts", "sxm-sound-check.py"))
sc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sc)


def card(active, profiles, name="alsa_card.pci-0000_0c_00.4"):
    return {"name": name, "active_profile": active, "properties": {"device.description": "Starship/Matisse HD Audio"},
            "profiles": profiles}


def sink(name, desc, mute=False, pct="60%", ports=None, active_port=None):
    return {"name": name, "description": desc, "mute": mute,
            "volume": {"front-left": {"value_percent": pct}, "front-right": {"value_percent": pct}},
            "ports": ports or [], "active_port": active_port}


ANALOG = sink("alsa_output.pci-0000_0c_00.4.analog-stereo", "Starship/Matisse HD Audio Analog Stereo",
              ports=[{"name": "analog-output-lineout", "description": "Line Out", "availability": "available"},
                     {"name": "analog-output-headphones", "description": "Headphones", "availability": "not available"}],
              active_port="analog-output-headphones")
HDMI = sink("alsa_output.pci-0000_0a_00.1.hdmi-stereo", "Navi 31 HDMI/DP Audio Digital Stereo (HDMI)",
            ports=[{"name": "hdmi-output-0", "description": "HDMI / DisplayPort", "availability": "available"}],
            active_port="hdmi-output-0")


class Profiles(unittest.TestCase):
    def test_an_off_card_gets_its_analog_output_profile(self):
        c = card("off", {
            "off": {"sinks": 0, "sources": 0, "priority": 0, "available": True},
            "output:hdmi-stereo": {"sinks": 1, "sources": 0, "priority": 5900, "available": True},
            "output:analog-stereo+input:analog-stereo": {"sinks": 1, "sources": 1, "priority": 6565, "available": True},
            "output:analog-stereo": {"sinks": 1, "sources": 0, "priority": 6500, "available": True},
            "output:analog-surround-51": {"sinks": 1, "sources": 0, "priority": 1300, "available": False},
        })
        self.assertEqual(sc.pick_profile(c), "output:analog-stereo+input:analog-stereo")

    def test_a_card_already_on_is_left_alone(self):
        self.assertIsNone(sc.pick_profile(card("output:hdmi-stereo", {"output:hdmi-stereo": {"sinks": 1, "available": True, "priority": 1}})))

    def test_nothing_available_nothing_picked(self):
        self.assertIsNone(sc.pick_profile(card("off", {"off": {"sinks": 0, "available": True, "priority": 0},
                                                        "output:analog-stereo": {"sinks": 1, "available": False, "priority": 9}})))


class Sinks(unittest.TestCase):
    def test_no_real_output_means_a_driver_is_missing(self):
        self.assertTrue(sc.needs_driver([]))
        self.assertTrue(sc.needs_driver([sink("auto_null", "Dummy Output")]))
        self.assertFalse(sc.needs_driver([HDMI]))

    def test_fixes_for_a_muted_quiet_sink_on_an_unplugged_port(self):
        s = dict(ANALOG, mute=True, volume={"front-left": {"value_percent": "3%"}})
        cmds = [c for _, c in sc.sink_fixes(s)]
        self.assertIn(["pactl", "set-sink-mute", ANALOG["name"], "0"], cmds)
        self.assertIn(["pactl", "set-sink-volume", ANALOG["name"], "60%"], cmds)
        # Headphones are not plugged in, line out is: use line out.
        self.assertIn(["pactl", "set-sink-port", ANALOG["name"], "analog-output-lineout"], cmds)

    def test_a_healthy_sink_needs_nothing(self):
        self.assertEqual(sc.sink_fixes(HDMI), [])

    def test_volume_is_read_from_the_loudest_channel(self):
        self.assertEqual(sc.volume_percent(sink("x", "x", pct="35%")), 35)
        self.assertEqual(sc.volume_percent({"volume": {}}), 0)

    def test_outputs_listed_default_first_with_a_readable_name(self):
        out = sc.outputs([ANALOG, HDMI, sink("auto_null", "Dummy Output")], HDMI["name"])
        self.assertEqual([o["name"] for o in out], [HDMI["name"], ANALOG["name"]])
        self.assertTrue(out[0]["default"])
        self.assertIn("HDMI", out[0]["label"])


class Services(unittest.TestCase):
    def test_inactive_sound_services_are_started(self):
        state = {"pipewire": "active", "pipewire-pulse": "inactive", "wireplumber": "failed"}
        self.assertEqual(sc.service_fixes(state), [["systemctl", "--user", "enable", "--now", "pipewire-pulse", "wireplumber"]])
        self.assertEqual(sc.service_fixes({k: "active" for k in state}), [])

    def test_missing_driver_packages(self):
        installed = {"alsa-ucm-conf"}
        self.assertEqual(sc.missing_packages(installed), ["sof-firmware", "alsa-firmware"])


if __name__ == "__main__":
    unittest.main()
