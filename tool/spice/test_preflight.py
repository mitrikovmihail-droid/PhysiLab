"""Regression: strict preflight rejects a different solver/model convention."""
import math
from unittest import TestCase, mock
from types import SimpleNamespace
from preflight import preflight, NG_VT, SI_VT


def valid_output():
    def current(vt):
        return 2.52e-9 * math.expm1(.45 / vt) + .45e-13
    return f"""ngspice-44.2
@sm[roff] = inf
@sm[goff] = 0.0
@sm[ron] = 0.01
@sm[gon] = 100
v(out) = 0.0
v(outon) = {48 * 48 / (48 + .01):.12g}
i(vtest) = {-current(NG_VT):.12g}
i(vnorm) = {-current(SI_VT):.12g}
"""


class PreflightTest(TestCase):
    def result(self, output, code=0):
        return SimpleNamespace(stdout=output, stderr="", returncode=code)

    @mock.patch("preflight.invoke")
    def test_exact_native_parameters(self, invoke):
        invoke.return_value = self.result(valid_output())
        self.assertEqual(preflight(), "44.2")

    @mock.patch("preflight.invoke")
    def test_default_off_leakage_is_rejected(self, invoke):
        invoke.return_value = self.result(valid_output().replace("@sm[goff] = 0.0", "@sm[goff] = 1e-12"))
        with self.assertRaisesRegex(RuntimeError, "exact zero GOFF"):
            preflight()

    @mock.patch("preflight.invoke")
    def test_unverified_version_rejected(self, invoke):
        invoke.return_value = self.result(valid_output().replace("44.2", "45.0"))
        with self.assertRaisesRegex(RuntimeError, "validate any other version"):
            preflight()

    @mock.patch("preflight.invoke")
    def test_wrong_normalized_current_rejected(self, invoke):
        invoke.return_value = self.result(valid_output().replace("i(vnorm) = ", "i(vnorm) = 1 # "))
        with self.assertRaisesRegex(RuntimeError, "normalized SI thermal"):
            preflight()
