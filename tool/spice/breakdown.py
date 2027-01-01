"""Verified ngspice 44.2 shifted reverse-breakdown law and domain gate."""
import math
from pathlib import Path
import re
import tempfile

from ngspice_backend import invoke
from preflight import SI_VT, N_SCALE, fatal_diagnostics

# App junction() uses exp for -40 <= x <= 80 and a tangent above 80.
# The native shifted diode is used only inside this domain; below -40 the
# correction reproduces the app's constant reverse-current cutoff.
def validate_domain(rows):
    if not rows:
        raise ValueError("Missing native breakdown domain data")
    for row in rows:
        if not row or len(row) % 2 or any(not math.isfinite(v) for v in row):
            raise ValueError("Invalid native breakdown domain data")
        for a, j in zip(row[::2], row[1::2]):
            if (a - j) / (2 * SI_VT) > 80:
                raise ValueError("Breakdown above x=80: native exponential does not represent the app tangent continuation")


def _card(id, cathode, junction, uz):
    """Same emitted law as export.dart; independently verify native current."""
    v = f"(v({id}b)-v({junction}))"
    x = f"({v}/{2 * SI_VT})"
    return (
        f"V{id}b {cathode} {id}b {uz}\n"
        f"D{id}b {id}b {junction} {id}bm\n"
        f".model {id}bm D(IS=0.005 N={2 * N_SCALE} RS=0 CJO=0)\n"
        f"I{id}b {cathode} {junction} DC 0.005\n"
        f"B{id}bc {id}b {junction} I=ternary_fcn({x} < -3,0.005*(ternary_fcn({x} < -40,0,exp(min({x},80)))-(3/(2.718281828459045*max(-{x},3)))^3),0)-1e-13*{v}\n"
    )


def breakdown_preflight():
    xs = [-300, -41, -40, -20, -10, -3.00001, -3, -2.99999, -2, 0, 1, 10, 20]
    deck = "* PhysiLab native reverse-breakdown check\n.options temp=26.85 tnom=26.85 reltol=1e-6 abstol=1e-14 vntol=1e-9 gmin=1e-13 numdgt=12\n"
    for i, x in enumerate(xs):
        deck += f"Vtest{i} n{i} 0 {15 + x * 2 * SI_VT}\n" + _card(f"br{i}", f"n{i}", "0", 15)
    deck += ".control\nset numdgt=12\nop\nprint " + " ".join(f"i(vtest{i})" for i in range(len(xs))) + "\nquit\n.endc\n.end\n"
    with tempfile.TemporaryDirectory(prefix="physilab-breakdown-preflight-") as tmp:
        path = Path(tmp) / "breakdown.cir"
        path.write_text(deck)
        p = invoke(path)
    output = p.stdout + "\n" + p.stderr
    if p.returncode or fatal_diagnostics(output):
        raise RuntimeError("Native reverse breakdown preflight failed\n" + output[-4000:])
    for i, x in enumerate(xs):
        value = re.search(rf"i\(vtest{i}\)\s*=\s*([+\-0-9.eE]+)", output, re.I)
        expected = .005 * math.exp(x) if x >= -40 else 0.0
        # Tolerance is solely for this configuration probe (native output
        # precision and current cancellation); catalogue tolerances unchanged.
        if not value or not math.isclose(-float(value[1]), expected, rel_tol=1e-10, abs_tol=2e-14):
            raise RuntimeError(f"Native reverse breakdown law differs at x={x}")
    print("ngspice 44.2 reverse cubic and gmin correction verified across cutoff, -3 and knee")


if __name__ == "__main__":
    breakdown_preflight()
