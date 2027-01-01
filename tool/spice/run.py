#!/usr/bin/env python3
"""Решава изнесените схеми с ngspice и записва еталонните стойности (JSON)."""
import bisect, glob, json, math, os, subprocess, sys
from pathlib import Path
from ngspice_backend import invoke
from preflight import preflight, fatal_diagnostics
from concurrent.futures import ThreadPoolExecutor

src, dst = [str(Path(p).resolve()) for p in sys.argv[1:3]]
version = preflight()
maxstep_divisor = int(os.environ.get('SPICE_MAXSTEP_DIVISOR', '4'))
if maxstep_divisor < 4:
    sys.exit('Refinement divisor must be at least 4; no coarser reference accepted.')
# Моментите не съвпадат с фронтовете на импулсите, където стойността скача.
SAMPLES = [(i - 0.4142) / 12 for i in range(1, 13)]

# Прецизен изправител с идеален усилвател: ngspice се справя само с
# добавен капацитет, който изкривява изхода. Проверява се аналитично.
UNRELIABLE = {"an.detector_1"}


def solve(cir):
    """Solve only the exact exported deck: no CJO or tolerance fallbacks."""
    r = attempt(cir, open(cir).read())
    if r[1]:
        r[1]["try"] = 0
        r[1]["ngspice_version"] = version
        if r[1]["mode"] == "transient":
            r[1]["maxstep_divisor"] = maxstep_divisor
            r[1]["prescribed_edges_checked"] = True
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
        if not isinstance(meta.get("events"), list):
            return os.path.basename(base), None, "Missing prescribed-event metadata; re-export"
        step = meta["dt"]
        run = f"tran {step} {meta['stop']} 0 {step / maxstep_divisor}" + ("" if meta["fromDc"] else " uic")
        out = f"wrdata {dat} " + " ".join(nodes)
    text += f".control\nset numdgt=12\nset wr_singlescale\noption method=gear itl4=200\n{run}\n{out}\nquit\n.endc\n.end\n"
    run_file = base + ".run.cir"
    open(run_file, "w").write(text)
    try:
        p = invoke(run_file, timeout=100)
    except subprocess.TimeoutExpired:
        return os.path.basename(base), None, "timeout"
    output = p.stdout + p.stderr
    if p.returncode or fatal_diagnostics(output) or not os.path.exists(dat):
        return os.path.basename(base), None, output[-1000:]
    rows = [[float(x) for x in l.split()] for l in open(dat) if l.strip()]
    if not rows or any(not math.isfinite(x) for row in rows for x in row):
        return os.path.basename(base), None, "Missing or nonfinite native data"
    if mode == "dc":
        return os.path.basename(base), {"mode": mode, "v": rows[0][1:]}, None
    if mode == "ac":
        return os.path.basename(base), {"mode": mode, "v": rows[0][1:]}, None
    if abs(rows[-1][0] - meta["stop"]) > max(1e-15, meta["stop"] * 1e-10):
        return os.path.basename(base), None, "ngspice спря преди края: t = %g" % rows[-1][0]
    times = [row[0] for row in rows]
    if any(b < a for a, b in zip(times, times[1:])):
        return os.path.basename(base), None, "Decreasing native sample times"
    pts = []
    for s in SAMPLES:
        t = s * meta["stop"]
        if t in meta["events"]:
            return os.path.basename(base), None, f"Requested sample lies at a prescribed jump: {t}"
        i = bisect.bisect_left(times, t)
        if i >= len(times) or (i == 0 and times[i] != t):
            return os.path.basename(base), None, f"Native data do not bracket sample {t}"
        if times[i] == t:
            j = bisect.bisect_right(times, t)
            # Duplicate times are legitimate at native abrupt transitions.
            # A requested instant exactly coincident with unequal values has
            # no unambiguous side; fail rather than pick a favourable sample.
            if any(row[1:] != rows[i][1:] for row in rows[i:j]):
                return os.path.basename(base), None, f"Ambiguous native jump at sample {t}"
            pts.append(rows[i][1:])
            continue
        a, b = rows[i - 1], rows[i]
        if any(a[0] <= edge <= b[0] for edge in meta["events"]):
            return os.path.basename(base), None, f"Native interpolation brackets a prescribed jump at sample {t}; refine"
        w = (t - a[0]) / (b[0] - a[0])
        pts.append([x + (y - x) * w for x, y in zip(a[1:], b[1:])])
    return os.path.basename(base), {"mode": mode, "t": [s * meta["stop"] for s in SAMPLES], "v": pts}, None


print("Explicit analytical-only exclusions:", ", ".join(sorted(UNRELIABLE)))
with ThreadPoolExecutor(min(os.cpu_count() or 1, 8)) as ex:
    res = list(ex.map(solve, sorted(f for f in glob.glob(src + "/*.cir") if ".run." not in f and os.path.basename(f)[:-4] not in UNRELIABLE)))
ok = {k: v for k, v, e in res if v}
for k, v, e in res:
    if e:
        print("ГРЕШКА", k, e)
if not res or len(ok) != len(res):
    sys.exit(f"Непълен износ: {len(ok)} от {len(res)}. Не е записан нов еталон.")
json.dump(ok, open(dst, "w"), separators=(",", ":"), sort_keys=True)
print(len(ok), "еталона от", len(res))
