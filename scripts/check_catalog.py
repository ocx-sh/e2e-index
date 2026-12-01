#!/usr/bin/env python3
"""Fail when a catalog entry's digest differs from the sha256 of its root file.

Usage: check_catalog.py [WIRE_DIR]   (default: the repository root)
A catalog and its roots must agree before signing: a client that enforces the signed catalog rejects a root whose digest it does not list.
"""
import hashlib, json, sys
from pathlib import Path

wire = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
listed = json.loads((wire / "c" / "index.json").read_text())["packages"]
roots = {p.relative_to(wire / "p").with_suffix("").as_posix() for p in (wire / "p").glob("*/*.json")}
bad = [f"{r}: catalog has {listed.get(r)}, root file hashes to sha256:{hashlib.sha256((wire / 'p' / (r + '.json')).read_bytes()).hexdigest()}"
       for r in sorted(roots) if listed.get(r) != f"sha256:{hashlib.sha256((wire / 'p' / (r + '.json')).read_bytes()).hexdigest()}"]
bad += [f"{r}: catalog lists a package with no root file" for r in sorted(set(listed) - roots)]
print("\n".join(bad) or f"catalog matches its {len(roots)} roots")
sys.exit(1 if bad else 0)
