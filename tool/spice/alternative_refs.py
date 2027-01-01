"""Diagnostic alternative references, NOT native synchronized release passes.

Only the exact evidence decks from the verified e987f88 Flutter transfer are
accepted. Any changed topology/model must be reviewed before using this
specialized physical reduction. No fixture, tolerance or standard runner is
modified.  Run: python tool/spice/alternative_refs.py /path/to/bundle.json
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import tempfile

from ngspice_backend import invoke
from preflight import preflight, fatal_diagnostics

HASHES = {
    "pw.bridge_1": "777a05576472842437302ef1ddaad279d72f19eb176253f0ca24631c1b4dd4a0",
    "me.electromagnet_1": "11967c66db1a5efd1c594398cc0acecb0d3b1f4f243ae75e1c794f2693af34c6",
    "sd.opto_1": "705f8ae9c615e656d1c82eb02590f900e8ada1da4442f9dad747aef8b0f70057",
}
METAS = {
    "pw.bridge_1": {"mode": "transient", "nodes": 4, "f": 50., "stop": .08, "dt": 2e-5, "fromDc": False, "events": []},
    "me.electromagnet_1": {"mode": "transient", "nodes": 3, "f": 0., "stop": .05200000000000001, "dt": 2.6000000000000005e-5, "fromDc": False, "events": [.001999999999]},
    "sd.opto_1": {"mode": "transient", "nodes": 6, "f": 1000., "stop": .003, "dt": 1.5e-6, "fromDc": False,
                  "events": [.000499999999, .000999999999, .001499999999, .001999999999, .002499999999, .002999999999]},
}


def case(bundle, name):
    c = bundle["cases"][name]
    if hashlib.sha256(c["deck"].encode()).hexdigest() != HASHES[name] or c["meta"] != METAS[name]:
        raise ValueError("Changed physical model or metadata: " + name)
    times = [(i - .4142) / 12 * c["meta"]["stop"] for i in range(1, 13)]
    if c["app"]["mode"] != "transient" or c["app"]["t"] != times or any(t in c["meta"]["events"] for t in times):
        raise ValueError("Unexpected sample grid: " + name)
    if len(c["app"]["v"]) != 12 or any(len(v) != c["meta"]["nodes"] - 1 or not all(map(math.isfinite, v)) for v in c["app"]["v"]):
        raise ValueError("Malformed app output: " + name)
    return c


def compare(app, ref):
    if len(app) != len(ref) or any(len(a) != len(b) for a, b in zip(app, ref)):
        raise ValueError("Missing samples")
    a = [x for row in app for x in row]
    b = [x for row in ref for x in row]
    if not all(map(math.isfinite, a + b)):
        raise ValueError("Nonfinite result")
    error = max(abs(x - y) for x, y in zip(a, b)) / max(1e-6, *map(abs, b))
    if error >= .01:
        raise ValueError(f"Original transient criterion failed: {error}")
    return error


def native(deck, command, nodes, stop=None):
    with tempfile.TemporaryDirectory(prefix="physilab-alt-reference-") as tmp:
        root = Path(tmp)
        dat = root / "native.dat"
        cir = root / "native.cir"
        cir.write_text(deck + f".control\nset numdgt=12\nset wr_singlescale\noption method=gear itl4=200\n{command}\nwrdata {dat} "
                       + " ".join(f"v(n{i})" for i in range(1, nodes)) + "\nquit\n.endc\n.end\n")
        p = invoke(cir)
        if p.returncode or fatal_diagnostics(p.stdout + p.stderr) or not dat.exists():
            raise RuntimeError("Independent native calculation aborted: " + (p.stdout + p.stderr)[-1000:])
        rows = [list(map(float, line.split())) for line in dat.read_text().splitlines() if line.strip()]
    if not rows or any(len(r) != nodes or not all(map(math.isfinite, r)) for r in rows):
        raise ValueError("Malformed native data")
    if stop is None:
        if len(rows) != 1:
            raise ValueError("Unexpected OP row count")
    elif abs(rows[-1][0] - stop) > max(1e-15, stop * 1e-10) or any(a[0] > b[0] for a, b in zip(rows, rows[1:])):
        raise ValueError("Incomplete native segment")
    return rows


def opto(c):
    # No capacitor, inductor, or physical device state; a voltage pulse is
    # the only time dependence. Thus each interval solves identical DC KCL.
    points = {}
    for level in (0, 1):
        d, n = re.subn(r"Vx0c x0c 0 PULSE\(.*\)", f"Vx0c x0c 0 DC {level}", c["deck"])
        if n != 1:
            raise ValueError("Expected one prescribed pulse control")
        points[level] = native(d, "op", 6)[0][1:]
    ref = [points[(1 + sum(e <= t for e in c["meta"]["events"])) % 2] for t in c["app"]["t"]]
    print("sd.opto_1: independent memoryless native OP mapping, relative error", compare(c["app"]["v"], ref))


def electromagnet(c, divisor):
    import bisect
    m = c["meta"]
    t = m["events"][0]
    # Open contact = exact zero conductance, inductor initially 0 A, only
    # resistor/leak to ground. Before closing n2=0 and I_L=0 exactly.
    # On close inductor current continuous, switch becomes fixed Ron=.001.
    # Restart the identical linear state equation at event with IC=0.
    d, n = re.subn(r"Sx0.*\n.model x0m.*\nVx0c.*\n", "Rx0 n1 n2 .001\n", c["deck"])
    if n != 1:
        raise ValueError("Expected one ideal timed switch")
    stop = m["stop"] - t
    rows = native(d, f"tran {m['dt']} {stop} 0 {m['dt']/divisor} uic", 3, stop)
    ts = [r[0] for r in rows]
    ref = []
    for q in c["app"]["t"]:
        if q < t:
            ref.append([10., 0.])
            continue
        z = q - t
        i = bisect.bisect_left(ts, z)
        if not 0 < i < len(ts):
            raise ValueError("Sample not bracketed in converged segment")
        a, b = rows[i - 1], rows[i]
        fraction = (z - a[0]) / (b[0] - a[0])
        ref.append([x + (y - x) * fraction for x, y in zip(a[1:], b[1:])])
    print(f"me.electromagnet_1: exact event-segment native solve dt/{divisor}, relative error", compare(c["app"]["v"], ref))


def bridge(c, divisors):
    import numpy as np
    from scipy.integrate import solve_ivp
    from scipy.optimize import brentq
    from scipy.special import wrightomega

    # Validated exact deck constants. Terminal diode I has unique root since
    # series resistance is positive and junction I(V) nondecreasing.
    A, f, Is, n, Rs, C, R, G = 16.970562748477143, 50., 2.52e-9, 1.752, .568, .00047, 100., 1e-12
    nvt = n * 1.380649e-23 * 300 / 1.602176634e-19
    logk = math.log(Rs * Is / nvt)
    max_residual = 0.
    x_min, x_max = math.inf, -math.inf

    def diode(v):
        nonlocal x_min, x_max
        if (v + Rs * Is) / nvt < -40:
            i = -Is
        else:
            # I = Is(expm1((v-Rs*I)/nvt)); Wright Omega is the stable
            # Lambert-W formulation without overflow.
            i = nvt / Rs * wrightomega(logk + (v + Rs * Is) / nvt) - Is
            x = (v - Rs * i) / nvt
            if x > 80:
                z = Is * math.exp(80)
                i = (z * (1 + v / nvt - 80) - Is) / (1 + z * Rs / nvt)
            elif x < -40:
                i = -Is
        x = (v - Rs * i) / nvt
        x_min, x_max = min(x_min, x), max(x_max, x)
        return i

    def nodes(t, x):
        nonlocal max_residual
        V = A * math.sin(2 * math.pi * f * t)

        def balance(y):
            p, q = y + x/2, y - x/2
            return diode(V-p) + diode(-p) - diode(q-V) - diode(q) - G*(p+q)

        # p=n2, q=n3, x=p-q, y=(p+q)/2. The common-mode balance
        # derivative is strictly <= -2G, so it has a unique physical root.
        y = brentq(balance, min(0., V)-abs(x)-1, max(0., V)+abs(x)+1, xtol=1e-13, rtol=1e-14)
        max_residual = max(max_residual, abs(balance(y)))
        return V, y + x/2, y - x/2

    def rhs(t, xs):
        x = xs[0]
        V, p, _ = nodes(t, x)
        return [(diode(V-p) + diode(-p) - x/R - G*p) / C]

    times = c["app"]["t"]
    app = [[a[0], a[1]-a[2]] for a in c["app"]["v"]]
    refs = []
    for div in divisors:
        sol = solve_ivp(rhs, (0, c["meta"]["stop"]), [0.], method="DOP853", rtol=1e-10, atol=1e-12,
                        max_step=c["meta"]["dt"]/div, t_eval=times)
        if not sol.success or len(sol.t) != 12:
            raise ValueError("DAE integration did not converge")
        raw = [nodes(t, x) for t, x in zip(times, sol.y[0])]
        ref = [[v, p-q] for v, p, q in raw]
        refs.append(np.array(ref))
        print(f"pw.bridge_1: independent SciPy DAE dt/{div}, relative error {compare(app, ref):.12g}, RHS calls {sol.nfev}, "
              f"max KCL residual {max_residual:.12g} A, junction x range [{x_min:.9g}, {x_max:.9g}]")
    if len(refs) == 2:
        delta = np.max(np.abs(refs[0]-refs[1])) / np.max(np.abs(refs[1]))
        print("DAE refinement relative delta", delta)
        if delta >= 1e-8:
            raise ValueError("DAE refinement stability failed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path)
    parser.add_argument("--divisor", type=int, choices=[4, 16], action="append")
    args = parser.parse_args()
    divisors = args.divisor or [4, 16]
    b = json.loads(args.bundle.read_text())
    preflight()
    opto(case(b, "sd.opto_1"))
    for div in divisors:
        electromagnet(case(b, "me.electromagnet_1"), div)
    bridge(case(b, "pw.bridge_1"), divisors)


if __name__ == "__main__":
    main()
