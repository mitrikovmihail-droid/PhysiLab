"""Mandatory independent solver/physical-convention check for export.dart."""
import math
from pathlib import Path
import re
import tempfile

from ngspice_backend import invoke

NG_VT = 1.38064852e-23 * 300 / 1.6021766208e-19
SI_VT = 1.380649e-23 * 300 / 1.602176634e-19
N_SCALE = SI_VT / NG_VT
VERSION = "44.2"

# Check both the library's actual old constant and the emitted equivalent
# diode exponent, and prove ideal-open switch matrix conductance is zero.
DECK = f"""* PhysiLab exact reference preflight
.options temp=26.85 tnom=26.85 reltol=1e-6 abstol=1e-14 vntol=1e-9 gmin=1e-13 numdgt=12
Vtest vtest 0 DC 0.45
Dtest vtest 0 dm
.model dm D(IS=2.52e-9 N=1 RS=0 CJO=0)
Vnorm vnorm 0 DC 0.45
Dnorm vnorm 0 dnormm
.model dnormm D(IS=2.52e-9 N={N_SCALE:.17g} RS=0 CJO=0)
Vsrc vp 0 48
Vctrl ctl 0 0
Vctrlon ctlon 0 1
Soff vp out ctl 0 sm OFF
Son vp outon ctlon 0 sm ON
.model sm SW(VT=0.5 VH=0 RON=0.01 ROFF=1e309)
Rref out 0 1e12
Rload outon 0 48
.control
set numdgt=12
version
op
print @sm[roff] @sm[goff] @sm[ron] @sm[gon] v(out) v(outon) i(vtest) i(vnorm)
quit
.endc
.end
"""


def fatal_diagnostics(output):
    return bool(re.search(r"timestep too small|simulation\(s\) aborted|simulation interrupted|\berror:|\bfatal\b", output, re.I))


def preflight():
    with tempfile.TemporaryDirectory(prefix="physilab-spice-preflight-") as tmp:
        path = Path(tmp) / "preflight.cir"
        path.write_text(DECK)
        p = invoke(path)
    output = p.stdout + "\n" + p.stderr
    if p.returncode or fatal_diagnostics(output) or not re.search(r"\bngspice-44\.2\b", output, re.I):
        raise RuntimeError("Native ngspice 44.2 preflight failed; validate any other version explicitly.\n" + output[-4000:])

    def value(name):
        m = re.search(re.escape(name) + r"\s*=\s*([+\-0-9.eE]+|inf)", output, re.I)
        if not m:
            raise RuntimeError(f"ngspice preflight missing {name}\n" + output[-4000:])
        return float(m.group(1))

    def current(vt):
        # ngspice's specified gmin is a 1e-13 S physical numerical term.
        return 2.52e-9 * math.expm1(.45 / vt) + .45e-13

    checks = [
        (math.isinf(value("@sm[roff]")) and value("@sm[roff]") > 0, "ROFF infinity"),
        (value("@sm[goff]") == 0, "exact zero GOFF"),
        (value("@sm[ron]") == .01 and value("@sm[gon]") == 100, "unchanged RON/GON"),
        (value("v(out)") == 0, "isolated output zero"),
        (math.isclose(value("v(outon)"), 48 * 48 / (48 + .01), rel_tol=1e-11, abs_tol=0), "on-state voltage"),
        (math.isclose(-value("i(vtest)"), current(NG_VT), rel_tol=1e-10, abs_tol=0), "native thermal convention"),
        (math.isclose(-value("i(vnorm)"), current(SI_VT), rel_tol=1e-10, abs_tol=0), "normalized SI thermal exponent"),
    ]
    failed = [name for ok, name in checks if not ok]
    if failed:
        raise RuntimeError("ngspice preflight failed: " + ", ".join(failed) + "\n" + output[-4000:])
    print("ngspice 44.2 preflight: ideal-open GOFF=0; unchanged RON; native and normalized SI diode laws verified")
    return VERSION


if __name__ == "__main__":
    preflight()
