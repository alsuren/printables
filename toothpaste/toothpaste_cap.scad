// Replacement cap for a Colgate toothpaste tube (screw-on, internal sawtooth thread).
$fn = 120;

/* MEASURED (mm) */
thread_od   = 14.2;   // outside diameter of thread crests
barrel_d    = 12.6;   // thread root / barrel diameter
two_pitch   = 4.5;    // span of two thread turns
neck_len    = 10;     // threaded neck length
pitch       = two_pitch / 2;

/* PRINT TOLERANCES */
clear = 0.3;          // radial clearance
wall  = 2;
top   = 1.5;          // closed end thickness
steps = 72;           // sweep steps per turn

r_root  = barrel_d / 2 + clear;      // cap bore (over thread roots)
r_crest = thread_od / 2 + clear;     // bottom of cap groove
depth   = neck_len + 1;
outer_r = r_crest + wall;

// Sweep a closed (r,z) profile along a helix.
module helix_sweep(profile, turns) {
    n = len(profile);
    total = round(turns * steps);
    pts = [for (i = [0 : total], p = profile)
        let (a = 360 * i / steps, z = p[1] + pitch * i / steps)
        [p[0] * cos(a), p[0] * sin(a), z]];
    sides = [for (i = [0 : total - 1], j = [0 : n - 1])
        let (k = (j + 1) % n)
        [i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j]];
    start = [[for (j = [n - 1 : -1 : 0]) j]];
    end   = [[for (j = [0 : n - 1]) total * n + j]];
    polyhedron(pts, concat(sides, start, end), convexity = 10);
}

// Sawtooth groove: shallow ramp up, steep drop.
groove = [
    [r_root - 0.3, 0],
    [r_crest,      0.10 * pitch],
    [r_crest,      0.25 * pitch],
    [r_root - 0.3, 0.80 * pitch],
];

module cap() {
    difference() {
        cylinder(r = outer_r, h = depth + top);
        translate([0, 0, -0.01]) cylinder(r = r_root, h = depth + 0.01);
        intersection() {
            translate([0, 0, -pitch]) helix_sweep(groove, (depth + pitch) / pitch);
            translate([0, 0, -0.01]) cylinder(r = outer_r, h = depth + 0.01);
        }
    }
}

cap();
