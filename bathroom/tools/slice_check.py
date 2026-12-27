#!/usr/bin/env python3
"""Slice the plate STLs with the Bambu Studio CLI and report slicer warnings.

The CLI crashes on Bambu's stock profiles because they rely on inheritance, so
the profiles are flattened first. Supports are enabled (the SCAD models none:
the door gap and the toilet underside rely on them), so any remaining warning
is a real problem.
"""
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

APP = "/Applications/BambuStudio.app/Contents"
PROFILES = Path(APP + "/Resources/profiles/BBL")
MACHINE = "Bambu Lab A1 mini 0.4 nozzle"
PROCESS = "0.20mm Standard @BBL A1M"
FILAMENT = "Generic PLA @BBL A1M"


def load_index():
    index = {}
    for kind in ("machine", "process", "filament"):
        for f in (PROFILES / kind).glob("*.json"):
            try:
                j = json.loads(f.read_text())
            except ValueError:
                continue
            index[(kind, j.get("name"))] = j
    return index


def flatten(index, kind, name):
    j = index[(kind, name)]
    base = flatten(index, kind, j["inherits"]) if j.get("inherits") else {}
    base.update({k: v for k, v in j.items() if k != "inherits"})
    base.pop("instantiation", None)
    return base


def main(plates):
    index = load_index()
    work = Path(tempfile.mkdtemp(prefix="slice_check_"))
    files = {}
    for kind, name in (("machine", MACHINE), ("process", PROCESS), ("filament", FILAMENT)):
        j = flatten(index, kind, name)
        if kind == "process":
            j["enable_support"] = os.environ.get("SUPPORT", "1")
        files[kind] = work / f"{kind}.json"
        files[kind].write_text(json.dumps(j))

    failed = False
    for stl in plates:
        out = work / Path(stl).stem
        out.mkdir()
        proc = subprocess.run(
            [APP + "/MacOS/BambuStudio", "--debug", "3", "--orient", "0",
             "--load-settings", f"{files['machine']};{files['process']}",
             "--load-filaments", str(files["filament"]),
             "--slice", "0", "--outputdir", str(out), stl],
            capture_output=True, text=True)
        log = proc.stdout + proc.stderr
        warnings = sorted({l.split("] ")[-1] for l in log.splitlines()
                           if "slicing warnings" in l or "[error]" in l})
        info = [l.split("] ")[-1] for l in log.splitlines() if "Slicer_Info_Report" in l]
        print(f"== {stl}: exit {proc.returncode}")
        print("   " + (info[0].split("error_message=")[-1] if info else "no slice report"))
        for w in warnings:
            print("   WARNING:", w)
        failed |= proc.returncode != 0 or bool(warnings)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main(sys.argv[1:] or ["plates/plate_walls.stl", "plates/plate_furniture.stl"])
