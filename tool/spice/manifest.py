"""Validate a fresh catalogue export before invoking native ngspice."""
import json
import math
import re
from pathlib import Path

ANALYTICAL = {"an.detector_1"}


def numerical_decks(folder):
    root = Path(folder)
    rows = json.loads((root / "manifest.json").read_text())
    if not isinstance(rows, list) or not rows:
        raise ValueError("Missing catalogue manifest")
    seen, exported = set(), set()
    for row in rows:
        name, mode = row["id"], row["mode"]
        if name in seen or not re.fullmatch(r"[\w.-]+_\d+", name):
            raise ValueError(f"Invalid or duplicate ID: {name}")
        seen.add(name)
        if mode not in {"dc", "ac", "transient"} or row.get("analyticalOnly", False) is not (name in ANALYTICAL):
            raise ValueError(f"Invalid mode or analytical exclusion: {name}")
        if row["status"] == "unsupported" and row.get("unsupportedType"):
            continue
        if row["status"] != "exported" or row["unsupportedType"] is not None:
            raise ValueError(f"Invalid export status: {name}")
        exported.add(name)
        m = json.loads((root / f"{name}.json").read_text())
        if m["mode"] != mode or type(m["nodes"]) is not int or m["nodes"] < 2:
            raise ValueError(f"Invalid metadata: {name}")
        if mode == "ac" and not (math.isfinite(m["f"]) and m["f"] > 0):
            raise ValueError(f"Invalid frequency: {name}")
        if mode == "transient":
            if not all(math.isfinite(m[k]) and m[k] > 0 for k in ("dt", "stop")) or type(m["fromDc"]) is not bool:
                raise ValueError(f"Invalid transient setup: {name}")
            edges = m["events"]
            if not isinstance(edges, list) or edges != sorted(set(edges)) or any(not 0 < t <= m["stop"] for t in edges):
                raise ValueError(f"Invalid event grid: {name}")
    decks = {p.stem for p in root.glob("*.cir")}
    meta = {p.stem for p in root.glob("*.json")} - {"manifest"}
    if not exported - ANALYTICAL or decks != exported or meta != exported:
        raise ValueError("Exported file sets differ from manifest or contain no numerical case")
    return [str(root / f"{name}.cir") for name in sorted(exported - ANALYTICAL)]
