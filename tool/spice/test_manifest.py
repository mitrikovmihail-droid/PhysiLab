import json
import tempfile
import unittest
from pathlib import Path

from manifest import numerical_decks


class ManifestTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.manifest = self.root / "manifest.json"
        self.rows = [{"id": "sample_0", "mode": "dc", "status": "exported", "unsupportedType": None}]
        self.manifest.write_text(json.dumps(self.rows))
        (self.root / "sample_0.cir").write_text("* fixture")
        (self.root / "sample_0.json").write_text('{"mode":"dc","nodes":2}')

    def test_exact_membership(self):
        self.assertEqual(len(numerical_decks(self.root)), 1)
        (self.root / "extra.cir").touch()
        with self.assertRaises(ValueError):
            numerical_decks(self.root)

    def test_missing_case(self):
        (self.root / "sample_0.cir").unlink()
        with self.assertRaises(ValueError):
            numerical_decks(self.root)

    def test_duplicate(self):
        self.manifest.write_text(json.dumps(self.rows * 2))
        with self.assertRaises(ValueError):
            numerical_decks(self.root)

    def test_unsupported_exclusion(self):
        self.rows[0]["analyticalOnly"] = True
        self.manifest.write_text(json.dumps(self.rows))
        with self.assertRaises(ValueError):
            numerical_decks(self.root)

    def test_wrong_mode(self):
        self.rows[0]["mode"] = "transient"
        self.manifest.write_text(json.dumps(self.rows))
        with self.assertRaises(ValueError):
            numerical_decks(self.root)

    def test_breakdown_model_requires_domain_probe(self):
        (self.root / "sample_0.cir").write_text("* fixture\n.model x1bm D(IS=0.005 N=2 RS=0 CJO=0)\n")
        with self.assertRaisesRegex(ValueError, "metadata differs"):
            numerical_decks(self.root)
        (self.root / "sample_0.json").write_text('{"mode":"dc","nodes":2,"breakdownBranches":[["x1b","x1j"]]}')
        self.assertEqual(len(numerical_decks(self.root)), 1)

    def test_wrong_breakdown_branch_rejected(self):
        (self.root / "sample_0.json").write_text('{"mode":"dc","nodes":2,"breakdownBranches":[["x1b","x2j"]]}')
        with self.assertRaisesRegex(ValueError, "Invalid breakdown"):
            numerical_decks(self.root)
