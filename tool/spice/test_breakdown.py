import unittest
from breakdown import validate_domain, breakdown_preflight
from preflight import SI_VT


class BreakdownDomainTest(unittest.TestCase):
    def test_valid_reverse_and_forward_domains(self):
        validate_domain([[0, 20, 79.99 * 2 * SI_VT, 0]])

    def test_above_app_tangent_boundary_rejected(self):
        with self.assertRaisesRegex(ValueError, "above x=80"):
            validate_domain([[80.01 * 2 * SI_VT, 0]])

    def test_missing_nonfinite_and_odd_data_rejected(self):
        for rows in ([], [[]], [[0]], [[float("nan"), 0]]):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                validate_domain(rows)
