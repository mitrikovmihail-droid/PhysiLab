#!/usr/bin/env python3
"""Обновяване върху предишна версия без деинсталиране и без загуба на данни.

upgrade.py <предишен.apk> <нов.apk>

Старата версия се инсталира на чисто. През екрана ѝ се избират английски език и светла тема,
добавя се любим запис и се запазва схема. Новата се инсталира върху нея с `adb install -r`,
както при ръчно обновяване. Проверяват се записите на диска и какво показва новата версия.
Нужен е емулатор с `adb root` (без Google Play).
"""
import json
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

APP = "com.mitrikov.physilab"
PREFS = f"/data/data/{APP}/shared_prefs/FlutterSharedPreferences.xml"
SLOW = float(os.environ.get("UPGRADE_SLOW", "1"))  # множител за бавен емулатор


def adb(*args, check=True, timeout=300):
    r = subprocess.run(["adb", "-s", "emulator-5554", *args], capture_output=True, timeout=timeout * SLOW)
    out = (r.stdout + r.stderr).decode("utf-8", "replace")
    if check and r.returncode:
        sys.exit(f"adb {' '.join(args)}: {out}")
    return out


def nodes():
    """Елементите на екрана: (надпис, център). Самото четене включва семантиката на Flutter."""
    adb("shell", "rm", "-f", "/data/local/tmp/ui.xml", check=False)
    adb("shell", "uiautomator", "dump", "/data/local/tmp/ui.xml", check=False)
    raw = adb("exec-out", "cat", "/data/local/tmp/ui.xml", check=False)
    try:
        root = ET.fromstring(raw[raw.index("<?xml"):])
    except (ValueError, ET.ParseError):
        return []
    res = []
    for n in root.iter("node"):
        a, b, c, d = map(int, re.findall(r"-?\d+", n.get("bounds")))
        for s in {n.get("text"), n.get("content-desc")} - {"", None}:
            res.append((s, (a + c) // 2, (b + d) // 2))
    return res


def find(pattern, seconds=60):
    """Изчаква надпис. Редовете на Flutter се обединяват, затова се търси по ред."""
    end = time.time() + seconds * SLOW
    seen = []
    while time.time() < end:
        seen = nodes()
        for s, x, y in seen:
            if any(re.fullmatch(pattern, line) for line in s.splitlines()):
                return s, x, y
        time.sleep(1)
    shot("failure")
    sys.exit(f"Няма „{pattern}“ на екрана. Видими: {[s for s, _, _ in seen]}")


def tap(pattern):
    _, x, y = find(pattern)
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(1.5 * SLOW)


def back(n=1):
    for _ in range(n):
        adb("shell", "input", "keyevent", "4")
        time.sleep(1.5 * SLOW)


def shot(name):
    os.makedirs("dist", exist_ok=True)
    with open(f"dist/upgrade_{name}.png", "wb") as f:
        f.write(subprocess.run(["adb", "-s", "emulator-5554", "exec-out", "screencap", "-p"], capture_output=True).stdout)


def start():
    adb("shell", "am", "start", "-W", "-n", f"{APP}/.MainActivity")


def stop():
    time.sleep(2 * SLOW)  # SharedPreferences записва на диска във фонова нишка
    adb("shell", "am", "force-stop", APP)


def package():
    d = adb("shell", "dumpsys", "package", APP)
    info = {"uid": adb("shell", "stat", "-c", "%u", f"/data/data/{APP}").strip()}
    for k in ("versionCode", "versionName", "firstInstallTime", "lastUpdateTime"):
        m = re.search(rf"\b{k}=(.*?)(?: minSdk.*)?\s*$", d, re.M)
        if not m:
            sys.exit(f"dumpsys package не съдържа {k}:\n{d}")
        info[k] = m.group(1)
    return info


def prefs():
    raw = adb("exec-out", "cat", PREFS)
    return {n.get("name"): n.text or n.get("value") for n in ET.fromstring(raw[raw.index("<?xml"):])}


def main(old, new):
    adb("root")
    adb("wait-for-device")
    adb("uninstall", APP, check=False)
    adb("install", old)
    before = package()
    print("Предишна версия:", before)

    # Данните се създават от самото приложение.
    start()
    find("Физиката в действие", 120)
    tap("Настройки")
    tap("English")
    tap("Light")
    back()
    tap("Search a law, component, formula…")
    adb("shell", "input", "text", "series")
    tap("Series connection")
    tap("Favourites")
    tap("Open a copy in the laboratory")
    tap("Menu")
    tap("Save")
    find("Save the circuit")
    tap("Save")
    end = time.time() + 30 * SLOW
    while "flutter.circuits" not in prefs() and time.time() < end:
        time.sleep(1)
    shot("1_old")
    stop()
    saved = prefs()
    settings, favorites, circuits = (json.loads(saved["flutter." + k]) for k in ("settings", "favorites", "circuits"))
    assert settings["lang"] == "en" and settings["dark"] is False, settings
    assert favorites == ["dc.series"] and len(circuits) == 1 and len(circuits[0]["data"]["sch"]["parts"]) == 4, saved
    print(f"Записано: {len(saved)} ключа, любим {favorites[0]}, схема „{circuits[0]['name']}“")

    print("Обновяване:", adb("install", "-r", new).strip().splitlines()[-1])
    after = package()
    print("Нова версия:", after)
    assert int(after["versionCode"]) > int(before["versionCode"]), "versionCode не е по-голям"
    assert (after["uid"], after["firstInstallTime"]) == (before["uid"], before["firstInstallTime"]), "Приложението е преинсталирано"
    assert after["lastUpdateTime"] != before["lastUpdateTime"], "Няма обновяване"
    assert prefs() == saved, "Записите са променени при обновяването"

    # Новата версия чете същите данни и ги показва.
    adb("logcat", "-c")
    start()
    find("Physics in action", 120)
    shot("2_new_home")
    tap("Favourites")
    find("Series connection")
    find("Remove from favourites")
    shot("3_new_favourites")
    back()
    tap("Virtual laboratory")
    tap("Menu")
    tap("Open")
    tap(r"\d\d\.\d\d\.\d{4}, \d\d:\d\d")  # ред от списъка: име и дата на записа
    find(re.escape(circuits[0]["name"]))
    shot("4_new_circuit")
    stop()
    now = prefs()
    for k in ("settings", "favorites", "circuits"):
        assert now["flutter." + k] == saved["flutter." + k], f"Променен запис: {k}"
    errors = [x for x in adb("logcat", "-d").splitlines() if re.search("FATAL EXCEPTION|E/flutter|E flutter", x)]
    assert not errors, errors
    text = f"{before['versionCode']} -> {after['versionCode']}, без деинсталиране; настройки, любими и схеми са запазени"
    print("Обновяването работи:", text)
    if os.environ.get("GITHUB_ACTIONS"):
        print("::notice title=Upgrade::" + text)


if __name__ == "__main__":
    main(*sys.argv[1:3])
