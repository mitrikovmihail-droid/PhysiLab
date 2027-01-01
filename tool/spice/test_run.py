"""Exercise the reference generator CLI without a live simulator."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class ExportTest(unittest.TestCase):
    def test_empty_export_is_not_a_reference(self):
        with tempfile.TemporaryDirectory() as folder:
            dst = Path(folder) / "ref.json"
            (Path(folder) / "manifest.json").write_text("[]")
            result = subprocess.run([sys.executable, Path(__file__).with_name("run.py"), folder, dst], capture_output=True)
            self.assertIn(b"Invalid catalogue export", result.stderr)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(dst.exists())

    def test_existing_reference_unchanged(self):
        with tempfile.TemporaryDirectory() as folder:
            dst = Path(folder) / "ref.json"
            dst.write_text("keep")
            result = subprocess.run([sys.executable, Path(__file__).with_name("run.py"), folder, dst], capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"Refusing to overwrite", result.stderr)
            self.assertEqual(dst.read_text(), "keep")
