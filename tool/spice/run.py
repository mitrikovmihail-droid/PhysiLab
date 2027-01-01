#!/usr/bin/env python3
"""Решава изнесените схеми с ngspice и записва еталонните стойности (JSON)."""
import bisect, json, math, os, subprocess, sys, tempfile
from manifest import numerical_decks, ANALYTICAL
from breakdown import validate_domain, breakdown_preflight
from pathlib import Path
from ngspice_backend import invoke
from preflight import preflight, fatal_diagnostics
from concurrent.futures import ThreadPoolExecutor

src, dst = [str(Path(p).resolve()) for p in sys.argv[1:3]]
if os.path.lexists(dst):
    sys.exit("Refusing to overwrite existing reference.")
try:
    decks = numerical_decks(src)
except (ValueError, OSError, KeyError, TypeError) as exc:
    sys.exit(f"Invalid catalogue export: {exc}")
version = preflight()
if any(json.loads(Path(c).with_suffix('.json').read_text()).get('breakdownBranches') for c in decks):
    breakdown_preflight()
maxstep_divisor = int(os.environ.get('SPICE_MAXSTEP_DIVISOR', '4'))
if maxstep_divisor < 4:
    sys.exit('Refinement divisor must be at least 4; no coarser reference accepted.')
# Моментите не съвпадат с фронтовете на импулсите, където стойността скача.
SAMPLES = [(i - 0.4142) / 12 for i in range(1, 13)]

# Прецизен изправител с идеален усилвател: ngspice се справя само с
# добавен капацитет, който изкривява изхода. Проверява се аналитично.
UNRELIABLE = ANALYTICAL


def solve(cir):
    """Solve only the exact exported deck: no CJO or tolerance fallbacks."""
    text = Path(cir).read_text()
    r = attempt(cir, text)
    if r[1]:
        r[1]["deck"] = text
        r[1]["meta"] = json.loads(Path(cir).with_suffix(".json").read_text())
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
    branches = meta.get("breakdownBranches", [])
    branch_vectors = [f"v({n})" for pair in branches for n in pair]
    domain_dat = base + ".domain.dat"
    if os.path.exists(domain_dat):
        os.remove(domain_dat)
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
    if branches:
        if mode == "ac":
            # AC is a linearization; check accepted DC bias, not complex phasors.
            run = f"op\nwrdata {domain_dat} " + " ".join(branch_vectors) + "\n" + run
        else:
            out += " " + " ".join(branch_vectors)
    text += f".control\nset numdgt=12\nset wr_singlescale\noption method=gear itl4=200\n{run}\n{out}\nquit\n.endc\n.end\n"
    try:
        with tempfile.TemporaryDirectory() as temp:
            run_file = Path(temp) / "native.cir"
            run_file.write_text(text)
            p = invoke(run_file, timeout=100)
    except subprocess.TimeoutExpired:
        return os.path.basename(base), None, "timeout"
    output = p.stdout + p.stderr
    if p.returncode or fatal_diagnostics(output) or not os.path.exists(dat):
        return os.path.basename(base), None, output[-1000:]
    rows = [[float(x) for x in l.split()] for l in open(dat) if l.strip()]
    width = 1 + len(nodes) * (2 if mode == "ac" else 1)
    native_width = width + (len(branch_vectors) if mode != "ac" else 0)
    if any(len(row) != native_width for row in rows) or (mode != "transient" and len(rows) != 1):
        return os.path.basename(base), None, "Unexpected native data shape"
    if not rows or any(not math.isfinite(x) for row in rows for x in row):
        return os.path.basename(base), None, "Missing or nonfinite native data"
    if branches:
        try:
            if mode == "ac":
                bias = [[float(x) for x in line.split()] for line in open(domain_dat) if line.strip()]
                if len(bias) != 1 or len(bias[0]) != 1 + len(branch_vectors):
                    raise ValueError("Invalid native DC breakdown bias shape")
                validate_domain([bias[0][1:]])
            else:
                validate_domain([row[width:] for row in rows])
                rows = [row[:width] for row in rows]
        except (ValueError, OSError) as exc:
            return os.path.basename(base), None, str(exc)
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
    res = list(ex.map(solve, decks))
ok = {k: v for k, v, e in res if v}
for k, v, e in res:
    if e:
        print("ГРЕШКА", k, e)
if not res or len(ok) != len(res):
    sys.exit(f"Непълен износ: {len(ok)} от {len(res)}. Не е записан нов еталон.")
with open(dst, "x") as output:
    json.dump(ok, output, separators=(",", ":"), sort_keys=True)
print(len(ok), "еталона от", len(res))
