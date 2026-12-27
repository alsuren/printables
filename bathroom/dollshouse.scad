// 1:24 dollshouse bathroom, all units in mm. Origin at the inner floor corner
// by the door wall (x right, y toward the sloped-ceiling wall, z up).
// Select what to export with -D 'part="shell"' etc.:
//   assembly | interior (no ceiling) | shell | ceiling | shelf | tub | basin | toilet | radiator
// No supports are modelled; add them in the slicer (including the door gap).

part = "assembly";

K = 10 / 24;            // mm per real cm
W = 170 * K;            // inner width
L = 270 * K;            // inner length
H_FULL = 258 * K;       // full ceiling height
H_LOW = 85 * K;         // height at the far wall
Y_SLOPE = 112 * K;      // slope starts here
SLOPE_ANGLE = atan2(H_FULL - H_LOW, L - Y_SLOPE);

WT = 1.5;               // wall thickness
FT = 2.4;               // floor thickness
CT = 2;                 // ceiling thickness

DOOR_X0 = 16 * K;
DOOR_X1 = 87 * K;
DOOR_H = 200 * K;
DOOR_GAP = 0.6;         // gap round the door so the slicer can support it

// Peg and hole grid
PITCH = 6;
HOLE_D = 3.4;
PEG_D = 3.0;
PEG_H = 3.5;
MARGIN = 3;             // grid centre distance from the walls
FIT = 0.2;              // clearance between pegged fixtures and walls
SLOT = 0.6;             // clearance for the shelf and bath, which are dropped in

// Ceiling lattice and window
FRAME = 3;
BAR = 1.2;
BAR_PITCH = 5;
WIN_W = 73 * K;
WIN_FROM = 26 * K;      // along the slope from where it starts
WIN_LEN = 110 * K;
WIN_X0 = (W - WIN_W) / 2;
WIN_SURROUND = 2;

$fn = 32;

// Radiator pegs go through the right wall
RAD_T = 7 * K;
RAD_PEG_Y = [27, 37];
RAD_PEG_Z = 50 * K;

// Grid: columns centred in x, rows measured from the far wall
NX = floor((W - 2 * MARGIN) / PITCH) + 1;
X_START = (W - (NX - 1) * PITCH) / 2;
NY = floor((L - 2 * MARGIN) / PITCH) + 1;
function gx(i) = X_START + i * PITCH;
function gy(j) = L - MARGIN - j * PITCH;
function snap_x(x) = gx(max(0, min(NX - 1, round((x - X_START) / PITCH))));
function snap_y(y) = gy(max(0, min(NY - 1, round((L - MARGIN - y) / PITCH))));

module extrude_x(x0, x1) {
    translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(x1 - x0) children();
}

module peg(x, y) {
    translate([snap_x(x), snap_y(y), -PEG_H]) cylinder(d = PEG_D, h = PEG_H + 0.01);
}

module shell() {
    difference() {
        union() {
            translate([-WT, -WT, -FT]) cube([W + 2 * WT, L + 2 * WT, FT]);
            extrude_x(-WT, W + WT)
                polygon([[-WT, 0], [-WT, H_FULL], [Y_SLOPE, H_FULL],
                         [L + WT, H_LOW - WT * tan(SLOPE_ANGLE)], [L + WT, 0]]);
        }
        // room cavity
        translate([0, 0, 0]) cube([W, L, H_FULL + 5]);
        // doorway
        translate([DOOR_X0, -WT - 1, 0]) cube([DOOR_X1 - DOOR_X0, WT + 2, DOOR_H]);
        // radiator peg holes through the right wall
        for (y = RAD_PEG_Y)
            translate([W - 1, y, RAD_PEG_Z]) rotate([0, 90, 0]) cylinder(d = HOLE_D, h = WT + 2);
        // peg holes
        for (i = [0 : NX - 1], j = [0 : NY - 1])
            translate([gx(i), gy(j), -FT - 1]) cylinder(d = HOLE_D, h = FT + 2);
    }
    // door, printed closed inside the doorway
    translate([DOOR_X0 + DOOR_GAP, -WT, DOOR_GAP])
        cube([DOOR_X1 - DOOR_X0 - 2 * DOOR_GAP, WT, DOOR_H - 2 * DOOR_GAP]);
}

// Local frame on the underside of the slope, y running down the slope
module on_slope() {
    translate([0, Y_SLOPE, H_FULL]) rotate([-SLOPE_ANGLE, 0, 0]) children();
}

module lattice2d(w, l) {
    intersection() {
        square([w, l]);
        union() for (s = [45, -45], i = [-60 : 60])
            translate([w / 2, l / 2]) rotate(s)
                translate([i * BAR_PITCH - BAR / 2, -400]) square([BAR, 800]);
    }
}

// Lattice panel with a solid frame and an optional window hole (x0, y0, w, l)
module panel2d(w, l, win = undef) {
    difference() {
        union() {
            difference() {
                square([w, l]);
                translate([FRAME, FRAME]) square([w - 2 * FRAME, l - 2 * FRAME]);
            }
            translate([FRAME, FRAME]) intersection() {
                lattice2d(w - 2 * FRAME, l - 2 * FRAME);
                square([w - 2 * FRAME, l - 2 * FRAME]);
            }
            if (win != undef)
                translate([win[0] - WIN_SURROUND, win[1] - WIN_SURROUND])
                    square([win[2] + 2 * WIN_SURROUND, win[3] + 2 * WIN_SURROUND]);
        }
        if (win != undef) translate([win[0], win[1]]) square([win[2], win[3]]);
    }
}

module ceiling_assembled() {
    slope_len = (L + WT - Y_SLOPE) / cos(SLOPE_ANGLE);
    on_slope() translate([-WT, 0, 0]) linear_extrude(CT)
        panel2d(W + 2 * WT, slope_len, [WIN_X0 + WT, WIN_FROM, WIN_W, WIN_LEN]);
}

// Printed with the slope lying flat on the bed
module ceiling_print() {
    rotate([SLOPE_ANGLE, 0, 0]) translate([0, -Y_SLOPE, -H_FULL]) ceiling_assembled();
}

// Fixtures, modelled in place and pegged into the nearest grid holes

// Hollow tiled shelf: top slab and skirt, open underneath. It sits against the
// far wall and is held in place by it, so it has no pegs.
module shelf() {
    sx = SLOT; sy = L - 52 * K; w = W - 2 * SLOT; d = 52 * K - SLOT; h = 55 * K;
    difference() {
        translate([sx, sy, 0]) cube([w, d, h]);
        translate([sx + WT, sy + WT, -1]) cube([w - 2 * WT, d - 2 * WT, h - CT + 1]);
    }
}

// Bath sits on the floor with no pegs, shortened to leave a gap to the shelf
module tub() {
    d = 70 * K - SLOT;
    translate([SLOT, L - 122 * K, 0]) difference() {
        cube([W - 2 * SLOT, d, 55 * K]);
        translate([5 * K, 5 * K, 10 * K]) cube([W - 2 * SLOT - 10 * K, d - 10 * K, 50 * K]);
    }
}

module basin() {
    px = snap_x(17 * K);
    py = snap_y(82 * K);
    translate([FIT, 0, 0]) hull() {
        translate([0, 55 * K, 80 * K]) cube([30 * K, 55 * K, 5 * K]);
        translate([30 * K, 82.5 * K, 80 * K]) cylinder(r = 16 * K, h = 5 * K);
    }
    translate([px, py, 0]) cylinder(d = 7, h = 80 * K);
    peg(px, py);
}

module toilet() {
    translate([102 * K, FIT, 0]) cube([48 * K, 12 * K, 80 * K]);
    translate([126 * K, 39 * K, 0]) scale([1, 1.1, 1]) cylinder(r = 24 * K, h = 40 * K);
    peg(126 * K, 39 * K);
    peg(126 * K, 8 * K);
}

// Flat panel on the right wall, pegged through the wall holes
module radiator() {
    translate([W - RAD_T - FIT, 53 * K, 20 * K]) cube([RAD_T, 48 * K, 60 * K]);
    for (y = RAD_PEG_Y)
        translate([W - FIT - 0.01, y, RAD_PEG_Z]) rotate([0, 90, 0])
            cylinder(d = PEG_D, h = WT + FIT + 0.01);
}

// Printed upside down: top face on the bed, pegs pointing up
module flipped(top) { translate([0, 0, top]) rotate([180, 0, 0]) children(); }

module on_bed(z = PEG_H) { translate([0, 0, z]) children(); }

if (part == "assembly") {
    color([0.78, 0.74, 0.68]) shell();
    color("white") { shelf(); tub(); basin(); toilet(); }
    color("dimgray") radiator();
    color([0.75, 0.8, 0.9, 0.5]) ceiling_assembled();
} else if (part == "interior") {
    color([0.78, 0.74, 0.68]) shell();
    color("white") { shelf(); tub(); basin(); toilet(); }
    color("dimgray") radiator();
} else if (part == "shell") on_bed(FT) shell();
else if (part == "ceiling") ceiling_print();
else if (part == "shelf") flipped(55 * K) shelf();
else if (part == "tub") tub();
else if (part == "basin") flipped(85 * K) basin();
else if (part == "toilet") on_bed() toilet();
else if (part == "radiator")
    rotate([0, -90, 0]) translate([-(W - RAD_T - FIT), 0, 0]) radiator();
