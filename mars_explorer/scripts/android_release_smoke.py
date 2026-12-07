"""Run a local UI smoke on a dedicated, already-installed offline AVD.

Requires an unlocked emulator with TalkBack off. Does not alter connectivity,
clear storage, or install anything. Use only on an authorized test emulator.
"""

import argparse
import re
import subprocess
import time
import xml.etree.ElementTree as ET

APP = "com.example.explorador_marte"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb")
    parser.add_argument("--serial", default="emulator-5554")
    args = parser.parse_args()

    def adb(*command):
        return subprocess.check_output(
            [args.adb, "-s", args.serial, *command], text=True, timeout=30
        ).strip()

    def shell(*command):
        return adb("shell", *command)

    def nodes():
        path = "/sdcard/mars-smoke-ui.xml"
        shell("uiautomator", "dump", path)
        return ET.fromstring(adb("exec-out", "cat", path)).iter("node")

    def label(node):
        return node.get("content-desc") or node.get("text") or ""

    def get(value, prefix=False):
        for node in nodes():
            text = label(node)
            if (text.startswith(value) if prefix else text == value):
                return node
        raise AssertionError(f"Missing UI label: {value}")

    def tap_node(node, fx=0.5, fy=0.5):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        shell("input", "tap", str(int(x1 + fx * (x2 - x1))),
              str(int(y1 + fy * (y2 - y1))))
        time.sleep(0.3)

    def tap(value, prefix=False):
        tap_node(get(value, prefix))

    def offline():
        assert "Active default network: none" in shell(
            "dumpsys", "connectivity"
        )

    def cold():
        shell("am", "force-stop", APP)
        result = subprocess.run([args.adb, "-s", args.serial, "shell", "pidof", APP],
                                capture_output=True, text=True, timeout=10)
        assert not result.stdout.strip(), "Previous process still running"
        start = time.monotonic()
        launch = shell("am", "start", "-W", "-n", APP + "/.MainActivity")
        get("Mapa esquemático de perseverance", prefix=True)
        # UIAutomator needs an idle hierarchy: this is a host-observed upper
        # bound, not a Flutter first-interactive-frame timestamp.
        return round((time.monotonic() - start) * 1000), launch

    def edit_name(text):
        field = next(n for n in nodes()
                     if n.get("class") == "android.widget.EditText")
        tap_node(field)
        shell("input", "text", text.replace(" ", "%s"))
        shell("input", "keyevent", "4")  # Close the IME, not the editor.
        time.sleep(0.4)

    def list_page():
        tap("Expediciones\n", prefix=True)

    def new_route(name, points, budget=False):
        tap("Planificar")
        edit_name(name)
        for x, y in points:
            tap_node(get("Mapa de planificación", prefix=True), x, y)
        get(f"Ruta de {len(points)} puntos,", prefix=True)
        if budget:
            tap("Simular presupuesto de misión")
            estimate = label(get("Estimación de la ruta", prefix=True))
            assert "Distancia modelada:" in estimate
            assert "Dentro del presupuesto modelado" in estimate
            tap("Back")
        tap("Guardar expedición")
        tap("Back")

    def delete(name):
        # The delete button and dialog confirmation are separate actions.
        tap("Eliminar " + name)
        tap("Cancelar")
        get("Expedición " + name + ",", prefix=True)
        tap("Eliminar " + name)
        tap("Eliminar")
        assert not any(label(n).startswith("Expedición " + name + ",")
                       for n in nodes())

    a, b = (f"Smoke {role} {int(time.time())}" for role in ("A", "B"))
    offline()
    samples = [cold() for _ in range(5)]
    print("Cold observations (ms):", [ms for ms, _ in samples], flush=True)
    for _, launch in samples:
        print(launch, flush=True)
    tap("Explorar Curiosity", prefix=True)
    get("Puntos de paso (1394)")
    new_route(a, [(0.42, 0.50), (0.55, 0.39), (0.61, 0.61)], budget=True)
    new_route(b, [(0.45, 0.55), (0.58, 0.42)])
    print("Both rovers, save A/B and open simulation: OK", flush=True)
    cold()
    list_page()
    item = get("Expedición " + a + ",", prefix=True)
    assert "3 puntos" in label(item)
    tap_node(item)
    edit_name(" v")
    tap("Invertir el orden de la ruta")
    tap("Guardar expedición")
    tap("Back")
    a += " v"
    cold()
    list_page()
    get("Expedición " + a + ",", prefix=True)
    tap("Comparar expediciones")
    tap("Elegir ruta A")
    tap(a + " ·", prefix=True)
    tap("Elegir ruta B")
    tap(b + " ·", prefix=True)
    # Scroll past the shared form to the signed B minus A result.
    view = get("Diferencia (B − A)", prefix=True) if any(
        label(n).startswith("Diferencia (B − A)") for n in nodes()
    ) else None
    if view is None:
        width, height = map(int, shell("wm", "size").splitlines()[-1].split()[-1].split("x"))
        shell("input", "swipe", str(width // 2), str(height * 3 // 4),
              str(width // 2), str(height // 3), "500")
        view = get("Diferencia (B − A)", prefix=True)
    print("Signed release result:", label(view), flush=True)
    tap("Back")
    delete(a)
    delete(b)
    offline()
    print("Offline save, cold restart, rename, reorder, compare, cancel/delete: OK")


if __name__ == "__main__":
    main()
