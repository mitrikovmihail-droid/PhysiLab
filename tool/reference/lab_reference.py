"""Опорни стойности за моделите от виртуалната лаборатория.

Независим източник: ngspice (batch режим). Изход: test/fixtures/lab_reference.json
"""
import json, pathlib, re, subprocess, tempfile


def spice(text):
    with tempfile.TemporaryDirectory() as d:
        f = pathlib.Path(d) / 'a.cir'
        f.write_text(text)
        return subprocess.run(['ngspice', '-b', str(f)], capture_output=True, text=True, cwd=d).stdout


def values(out, name):
    return [float(x) for x in re.findall(rf'^{re.escape(name)} = (\S+)', out, re.M)]


res = {}
GP = 'IS=14f BF=200 BR=4 VAF=100 IKF=0.2 ISE=10f NE=1.5 TF=0.4n CJE=0 CJC=0 XTB=1.5 XTI=3 EG=1.11 TNOM=27'
for t in (300.15, 350.15):
    row = []
    for vb in (.55, .65, .75, .82):
        for vc in (.1, 2, 20):
            o = spice(f'''gp
.model q npn({GP})
Vc c 0 {vc}
Vb b 0 {vb}
Q1 c b 0 q
.options temp={t - 273.15} gmin=1e-15 reltol=1e-6 abstol=1e-16
.control
op
let ic = -i(vc)
let ib = -i(vb)
print ic
print ib
.endc
.end
''')
            row += values(o, 'ic') + values(o, 'ib')
    assert len(row) == 24, row
    res[f'gp_{t}'] = row

# λ(i) = L∞·i + (L0−L∞)·Is·th(i/Is), интегрирано с i като състояние:
# Ld(i)·di/dt = 10 − 0.5·i, което ngspice решава като ток в кондензатор 1 F.
o = spice('''sat
Bi 0 i I = (10 - 0.5*V(i))/(0.0005 + 0.0095*(1 - tanh(V(i))^2))
Ci i 0 1
Rz i 0 1e12
.ic v(i)=0
.options reltol=1e-7 abstol=1e-9
.tran 0.5u 2m 0 0.5u uic
.control
run
meas tran a1 find v(i) at=0.4m
meas tran a2 find v(i) at=0.8m
meas tran a3 find v(i) at=1.2m
meas tran a4 find v(i) at=1.6m
meas tran a5 find v(i) at=2m
.endc
.end
''')
res['sat_inductor'] = [float(x) for x in re.findall(r'^a\d\s+=\s+(\S+)', o, re.M)]
assert len(res['sat_inductor']) == 5, o
p = pathlib.Path(__file__).parents[2] / 'test/fixtures/lab_reference.json'
p.write_text(json.dumps(res, indent=1) + '\n')
print(p, {k: len(v) for k, v in res.items()})
