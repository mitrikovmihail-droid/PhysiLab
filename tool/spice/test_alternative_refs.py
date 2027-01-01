import hashlib
import unittest
from unittest.mock import patch

from alternative_refs import case, compare


class AlternativeEvidenceTest(unittest.TestCase):
    def test_alternative_is_bound_to_reviewed_deck_and_meta(self):
        meta = {"mode": "transient", "nodes": 2, "stop": 1., "events": []}
        times = [(i - .4142) / 12 for i in range(1, 13)]
        c = {"deck": "exact", "meta": meta, "app": {"mode": "transient", "t": times, "v": [[1.]] * 12}}
        b = {"cases": {"fixture": c}}
        with patch.dict("alternative_refs.HASHES", {"fixture": hashlib.sha256(b"exact").hexdigest()}), patch.dict(
            "alternative_refs.METAS", {"fixture": meta}
        ):
            self.assertIs(case(b, "fixture"), c)
            c["deck"] = "changed"
            with self.assertRaisesRegex(ValueError, "Changed physical model"):
                case(b, "fixture")

    def test_strict_comparison_failure_not_omitted(self):
        self.assertEqual(compare([[1.]], [[1.]]), 0)
        with self.assertRaisesRegex(ValueError, "criterion failed"):
            compare([[1.02]], [[1.]])
        with self.assertRaisesRegex(ValueError, "Missing samples"):
            compare([], [[1.]])
