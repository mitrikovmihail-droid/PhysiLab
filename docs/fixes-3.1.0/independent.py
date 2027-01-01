"""Four independent checks on decoded SPICE_V1 JSON, separate from native results."""
import json
import math
import sys
from pathlib import Path

from scipy.integrate import solve_ivp
from scipy.optimize import brentq
from scipy.special import wrightomega

cases = json.loads(Path(sys.argv[1]).read_text())['cases']
vt = 300 * 1.380649e-23 / 1.602176634e-19


def magnet(t):
    # Thevenin equivalent at the RL input, including the node leak.
    r = 1 / (1000 + 1e-12)
    i = 10_000 * r / (6 + r) * -math.expm1(-(6 + r) * (t - .002) / .05)
    return [10, r * (10_000 - i)] if t > .002 else [10, 0]


def tvs(t):
    # Piecewise constant excitation, no stored energy. Solve for junction voltage.
    if not .0002 < t % .001 < .0005:
        return [0, 0]

    def residual(u):
        i = .005 * math.exp((u - 15) / (2 * vt)) - 1e-9 * math.expm1(-u / (1.5 * vt))
        v = u + .1 * i
        return (60 - v) / 10 - v * (.001 + 1e-12) - i

    u = brentq(residual, 0, 16)
    return [60, (u + .6) / (1 + .1 * (.101 + 1e-12))]


def opto(t):
    source = 5 if t % .001 < .0005 else 0
    led = lambda v: 1e-18 * math.expm1(v / (1.3 * vt))
    u = brentq(lambda v: (source - v) / 330 - led(v) - v * 1e-12, 0, 2)
    # Let w=V3-V4. KCL of the isolated secondary gives V4.
    v4 = lambda w: (12 - w) * 1e-12 / (1 + 3e-12)
    w = brentq(lambda x: x / 2200 + led(u) * math.tanh((12 + x) / .2) + (x + v4(x)) * 1e-12, -12, 0)
    return [source, u, w + v4(w), v4(w), v4(w) - 12]


def bridge(times, divisor):
    # Symmetric bridge, differential mode. Shockley with series R via Wright omega.
    a, r, saturation = 1.752 * vt, .568, 2.52e-9
    offset = math.log(saturation * r / a) + saturation * r / a

    def diode(v):
        return a / r * wrightomega(offset + v / a) - saturation

    def source(t):
        return 12 * math.sqrt(2) * math.sin(100 * math.pi * t)

    def derivative(t, y):
        u, v = source(t), y[0]
        return [(diode((u - v) / 2) + diode((-u - v) / 2) - v * (.01 + .5e-12)) / .00047]

    sol = solve_ivp(derivative, (0, .08), [0], t_eval=times, max_step=2e-5 / divisor, rtol=1e-10, atol=1e-12)
    assert sol.success
    return [[source(t), v] for t, v in zip(times, sol.y[0], strict=True)]


for key, model in [('me.electromagnet_1', magnet), ('sd.tvs_0', tvs), ('sd.opto_1', opto), ('pw.bridge_1', bridge)]:
    app = cases[key]['app']
    times = app['t']
    assert len(times) == 12
    actual = app['v']
    if model is bridge:
        actual = [[u, p - n] for u, p, n in actual]
    for divisor in ([4, 16] if model is bridge else [None]):
        expected = bridge(times, divisor) if model is bridge else [model(t) for t in times]
        pairs = [(a, b) for x, y in zip(actual, expected, strict=True) for a, b in zip(x, y, strict=True)]
        assert all(math.isfinite(a) and math.isfinite(b) for a, b in pairs)
        ratio = max(abs(a - b) for a, b in pairs) / max(abs(b) for _, b in pairs)
        print(key, divisor, ratio)
        assert ratio < .01
