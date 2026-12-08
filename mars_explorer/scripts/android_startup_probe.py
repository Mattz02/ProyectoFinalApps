"""Sample visible map and first waypoint activation on the release test AVD."""

import argparse
import random
import statistics
import struct
import subprocess
import time
import xml.etree.ElementTree as ET

from android_release_smoke import APP


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb")
    parser.add_argument("--serial", default="emulator-5554")
    args = parser.parse_args()
    command = [args.adb, "-s", args.serial]

    def adb(*parts):
        return subprocess.check_output([*command, *parts], timeout=20)

    def cold():
        adb("shell", "am", "force-stop", APP)
        pid = subprocess.run([*command, "shell", "pidof", APP],
                             capture_output=True, check=False, timeout=10)
        assert not pid.stdout.strip()
        start = time.monotonic()
        adb("shell", "am", "start", "-n", APP + "/.MainActivity")
        return start

    def frame():
        raw = adb("exec-out", "screencap")
        width, height, pixel_format, _ = struct.unpack_from("<IIII", raw)
        assert (width, height, pixel_format) == (1080, 2400, 1)
        assert len(raw) == 16 + width * height * 4
        return raw

    def dump():
        path = "/sdcard/mars-startup-ui.xml"
        adb("shell", "uiautomator", "dump", path)
        raw = adb("exec-out", "cat", path)
        return [node.get("content-desc", "") for node in ET.fromstring(raw).iter("node")]

    def tap_waypoint():
        # Center of the first visible waypoint list item on this fixed AVD.
        adb("shell", "input", "tap", "470", "1650")

    def sample_offsets(x1, x2, y1, y2, background, target):
        offsets = []
        for y in range(y1, y2, 5):
            for x in range(x1, x2, 5):
                p = 16 + 4 * (y * 1080 + x)
                if background[p:p + 3] != target[p:p + 3]:
                    offsets.append(p)
        assert len(offsets) > 100
        return random.Random(19).sample(offsets, min(768, len(offsets)))

    def observe(start, template, offsets):
        for _ in range(18):
            actual = frame()
            matches = sum(actual[p:p + 3] == template[p:p + 3] for p in offsets)
            if matches >= 0.95 * len(offsets):
                return round((time.monotonic() - start) * 1000)
        raise AssertionError("Expected rendered frame was not detected")

    assert b"Active default network: none" in adb("shell", "dumpsys", "connectivity")
    cold()
    time.sleep(2)  # Reference calibration only; excluded from timed launches.
    labels = dump()
    assert any("708 puntos" in text for text in labels)
    assert any(text.startswith("Punto 3_0, Sol 13") for text in labels)
    map_template = frame()
    tap_waypoint()
    time.sleep(0.5)
    labels = dump()
    assert any("Sol 13" in text for text in labels)
    assert any("NASA/JPL" in text for text in labels)
    detail_template = frame()
    # Distinguish two visibly different states using two disjoint screen areas.
    map_offsets = sample_offsets(80, 1000, 580, 1450, detail_template, map_template)
    detail_offsets = sample_offsets(70, 990, 1470, 2080, map_template, detail_template)
    samples = []
    for _ in range(5):
        start = cold()
        seen = observe(start, map_template, map_offsets)
        tap_waypoint()
        responded = observe(start, detail_template, detail_offsets)
        samples.append((seen, responded))
        print("Observed map and waypoint response (ms):", seen, responded, flush=True)
    print("Median map and response (ms):", *(statistics.median(v) for v in zip(*samples)))
    print("Bounds include adb frame capture and touch injection, not engine timestamps.")


if __name__ == "__main__":
    main()
