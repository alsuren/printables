#!/usr/bin/env python3
"""Combine the part STLs into one STL per print plate (A1 mini, 180 x 180 mm).

Each part is moved in x/y so its bounding box sits at a free spot on the bed.
The parts are already modelled in their print orientation, so z is untouched.
"""
import re
import sys
from pathlib import Path

BED = 180
EDGE = 6    # keep clear of the bed edge
GAP = 5     # space between parts

PLATES = {
    "plate_walls": ["shell", "ceiling"],
    "plate_furniture": ["tub", "shelf", "toilet", "basin", "radiator"],
}

VERTEX = re.compile(r"vertex\s+(\S+)\s+(\S+)\s+(\S+)")


def read_triangles(path):
    verts = [tuple(map(float, m.groups())) for m in VERTEX.finditer(path.read_text())]
    return [verts[i:i + 3] for i in range(0, len(verts), 3)]


def bbox(tris):
    xs = [v[0] for t in tris for v in t]
    ys = [v[1] for t in tris for v in t]
    return min(xs), min(ys), max(xs), max(ys)


def normal(a, b, c):
    ux, uy, uz = (b[i] - a[i] for i in range(3))
    vx, vy, vz = (c[i] - a[i] for i in range(3))
    n = (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
    length = sum(x * x for x in n) ** 0.5 or 1.0
    return tuple(x / length for x in n)


def pack(parts):
    """Simple shelf packing, largest first. Returns {name: (dx, dy)}."""
    placed, x, y, row_h = {}, EDGE, EDGE, 0
    for name, tris in sorted(parts.items(), key=lambda p: -(bbox(p[1])[3] - bbox(p[1])[1])):
        x0, y0, x1, y1 = bbox(tris)
        w, h = x1 - x0, y1 - y0
        if x + w > BED - EDGE:
            x, y, row_h = EDGE, y + row_h + GAP, 0
        if y + h > BED - EDGE or x + w > BED - EDGE:
            sys.exit(f"{name} does not fit on the bed")
        placed[name] = (x - x0, y - y0)
        x, row_h = x + w + GAP, max(row_h, h)
    return placed


def write(path, tris):
    with path.open("w") as f:
        f.write(f"solid {path.stem}\n")
        for t in tris:
            n = normal(*t)
            f.write(f"facet normal {n[0]:.6g} {n[1]:.6g} {n[2]:.6g}\n outer loop\n")
            for v in t:
                f.write(f"  vertex {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}\n")
            f.write(" endloop\nendfacet\n")
        f.write(f"endsolid {path.stem}\n")


def main(src, dst):
    src, dst = Path(src), Path(dst)
    dst.mkdir(exist_ok=True)
    for plate, names in PLATES.items():
        parts = {n: read_triangles(src / f"{n}.stl") for n in names}
        offsets = pack(parts)
        merged = []
        for n, tris in parts.items():
            dx, dy = offsets[n]
            merged += [[(v[0] + dx, v[1] + dy, v[2]) for v in t] for t in tris]
        write(dst / f"{plate}.stl", merged)
        x0, y0, x1, y1 = bbox(merged)
        print(f"{plate}: {', '.join(names)} -> {x1 - x0:.0f} x {y1 - y0:.0f} mm used")


if __name__ == "__main__":
    main(*(sys.argv[1:3] or ["dollshouse", "plates"]))
