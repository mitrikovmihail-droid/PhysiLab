#!/usr/bin/env python3
"""Решава изнесените схеми с ngspice и записва еталонните стойности (JSON)."""
import glob, json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

src, dst = sys.argv[1:3]
# Моментите не съвпадат с фронтовете на импулсите, където стойността скача.
SAMPLES = [(i - 0.4142) / 12 for i in range(1, 13)]

# Прецизен изправител с идеален усилвател: ngspice се справя само с
# добавен капацитет, който изкривява изхода. Проверява се аналитично.
UNRELIABLE = {"an.detector_1"}


def solve(cir):
    """При несходимост на ngspice се опитва повторно: първо с 100 pF преходен
    капацитет на диодите, после и с по-хлабави допуски."""
    text = open(cir).read()
    soft = text.replace("CJO=0", "CJO=1e-10")
    loose = soft.replace("reltol=1e-6 abstol=1e-14 vntol=1e-9", "reltol=1e-4 abstol=1e-11 vntol=1e-7")
    for k, t in enumerate((text, soft, loose)):
        r = attempt(cir, t)
        if r[1]:
            r[1]["try"] = k
            return r
    return r


def attempt(cir, text):
    base = cir[:-4]
    meta = json.load(open(base + ".json"))
    nodes = [f"v(n{i})" for i in range(1, meta["nodes"])]
    mode, dat = meta["mode"], base + ".dat"
    if os.path.exists(dat):
        os.remove(dat)
    if mode == "dc":
        run = "op"
        out = f"wrdata {dat} " + " ".join(nodes)
    elif mode == "ac":
        run = f"ac lin 1 {meta['f']} {meta['f']}"
        out = f"wrdata {dat} " + " ".join(nodes)
    else:
        step = meta["dt"]
        run = f"tran {step} {meta['stop']} 0 {step / 4}" + ("" if meta["fromDc"] else " uic")
        out = f"wrdata {dat} " + " ".join(nodes)
    text += f".control\nset numdgt=12\nset wr_singlescale\noption method=gear itl4=200\n{run}\n{out}\nquit\n.endc\n.end\n"
    run_file = base + ".run.cir"
    open(run_file, "w").write(text)
    try:
        p = subprocess.run(["ngspice", "-b", run_file], capture_output=True, text=True, timeout=100)
    except subprocess.TimeoutExpired:
        return os.path.basename(base), None, "timeout"
    if not os.path.exists(dat):
        return os.path.basename(base), None, (p.stdout + p.stderr)[-300:]
    rows = [[float(x) for x in l.split()] for l in open(dat) if l.strip()]
    if mode == "dc":
        return os.path.basename(base), {"mode": mode, "v": rows[0][1:]}, None
    if mode == "ac":
        return os.path.basename(base), {"mode": mode, "v": rows[0][1:]}, None
    if rows[-1][0] < meta["stop"] * 0.999:
        return os.path.basename(base), None, "ngspice спря преди края: t = %g" % rows[-1][0]
    pts, k = [], 0
    for s in SAMPLES:
        t = s * meta["stop"]
        while k + 1 < len(rows) - 1 and rows[k + 1][0] < t:
            k += 1
        a, b = rows[k], rows[min(k + 1, len(rows) - 1)]
        w = 0 if b[0] == a[0] else min(1, max(0, (t - a[0]) / (b[0] - a[0])))
        pts.append([round(x + (y - x) * w, 9) for x, y in zip(a[1:], b[1:])])
    return os.path.basename(base), {"mode": mode, "t": [s * meta["stop"] for s in SAMPLES], "v": pts}, None


with ThreadPoolExecutor(os.cpu_count()) as ex:
    res = list(ex.map(solve, sorted(f for f in glob.glob(src + "/*.cir") if ".run." not in f and os.path.basename(f)[:-4] not in UNRELIABLE)))
ok = {k: v for k, v, e in res if v}
for k, v, e in res:
    if e:
        print("ГРЕШКА", k, e)
if not res or len(ok) != len(res):
    sys.exit(f"Непълен износ: {len(ok)} от {len(res)}. Не е записан нов еталон.")
json.dump(ok, open(dst, "w"), separators=(",", ":"), sort_keys=True)
print(len(ok), "еталона от", len(res))
