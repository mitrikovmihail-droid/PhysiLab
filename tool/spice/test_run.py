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
            result = subprocess.run([sys.executable, Path(__file__).with_name("run.py"), folder, dst])
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse(dst.exists())
