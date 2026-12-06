#!/usr/bin/env python3
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
PBX = ROOT / "WaystoneTestApp.xcodeproj/project.pbxproj"
SCHEME = ROOT / "WaystoneTestApp.xcodeproj/xcshareddata/xcschemes/WaystoneTestApp.xcscheme"
PBX.parent.mkdir(parents=True, exist_ok=True)
SCHEME.parent.mkdir(parents=True, exist_ok=True)
PBX.write_text((ROOT / "project.pbxproj.template").read_text())
SCHEME.write_text((ROOT / "WaystoneTestApp.xcscheme.template").read_text())
print("wrote", PBX.stat().st_size)
