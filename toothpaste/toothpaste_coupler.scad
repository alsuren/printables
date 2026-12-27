// Coupler joining two Colgate tubes nozzle-to-nozzle: two 8 mm threaded sections stacked.
// Only the outer end of each half is chamfered. Upper half is the lower half flipped, so each tube sees the same right-hand sawtooth thread.
$fn = 120;

thread_od = 14.2;
barrel_d  = 12.6;
pitch     = 4.5 / 2;
section_h = 8;
clear     = 0.3;
wall      = 2;
steps     = 72;

r_root  = barrel_d / 2 + clear;
r_crest = thread_od / 2 + clear;
outer_r = r_crest + wall;      // also the hex across-flats radius
hex_r   = outer_r / cos(30);   // hex corner radius
chamfer_r = outer_r - 0.4;     // chamfer starts just inside the flats
chamfer_h = (hex_r - chamfer_r) * tan(30);  // 30 degree nut chamfer
height  = 2 * section_h;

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

groove = [
    [r_root - 0.3, 0],
    [r_crest,      0.10 * pitch],
    [r_crest,      0.25 * pitch],
    [r_root - 0.3, 0.80 * pitch],
];

module half() {
    difference() {
        intersection() {
            cylinder(r = hex_r, h = section_h, $fn = 6);
            rotate_extrude() polygon([[0, 0], [chamfer_r, 0], [hex_r, chamfer_h],
                                      [hex_r, section_h], [0, section_h]]);
        }
        translate([0, 0, -0.01]) cylinder(r = r_root, h = section_h + 0.02);
        intersection() {
            translate([0, 0, -pitch]) helix_sweep(groove, (section_h + 2 * pitch) / pitch);
            translate([0, 0, -0.01]) cylinder(r = outer_r, h = section_h + 0.02);
        }
    }
}

// Only the outer end of each half is chamfered. Upper half is the lower half turned upside down, so both tubes see the same thread
// and the sawtooth faces point in opposite directions.
module coupler() {
    half();
    translate([0, 0, height]) rotate([180, 0, 0]) half();
}

coupler();
