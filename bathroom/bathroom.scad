// Bathroom 3D model. Origin at the bottom-left inner corner of the plan
// (x to the right, y toward the tiled-shelf wall, z up). All units in cm.

W = 170;        // room width (x)
L = 270;        // room length (y)
H_FULL = 258;   // full ceiling height
H_LOW = 85;     // height at the topmost wall
Y_SLOPE = 112;  // full height up to here (from the bottom wall), then slopes down
T = 5;          // wall thickness (outside the room footprint)
CT = 3;         // ceiling thickness

DOOR_X0 = 16;
DOOR_X1 = 87;
DOOR_H = 200;

// Velux window in the sloping ceiling, measured along the slope
WIN_W = 73;
WIN_FROM_SLOPE_START = 26;   // slope start to bottom of window
WIN_LEN = 110;               // bottom to top of window
WIN_X0 = (W - WIN_W) / 2;    // 49 cm either side
SLOPE_ANGLE = atan2(H_FULL - H_LOW, L - Y_SLOPE);

wall_color = [0.75, 0.8, 0.9, 0.2];
floor_color = [0.78, 0.74, 0.68];

// Ceiling height as the polygon seen from the side (y, z)
module side_profile(extra = 0) {
    polygon([[0, 0], [0, H_FULL], [Y_SLOPE, H_FULL], [L, H_LOW], [L, 0]]);
}

module extrude_x(x0, x1) {
    translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(x1 - x0) children();
}

module floor_slab() {
    color(floor_color) translate([-T, -T, -T]) cube([W + 2 * T, L + 2 * T, T]);
}

module walls() {
    color(wall_color) {
        // left and right walls follow the sloped profile
        extrude_x(-T, 0) side_profile();
        extrude_x(W, W + T) side_profile();
        // top wall
        translate([-T, L, 0]) cube([W + 2 * T, T, H_LOW]);
        // bottom wall with doorway opening
        difference() {
            translate([-T, -T, 0]) cube([W + 2 * T, T, H_FULL]);
            translate([DOOR_X0, -T - 1, 0]) cube([DOOR_X1 - DOOR_X0, T + 2, DOOR_H]);
        }
    }
}

// Local frame lying on the underside of the slope, y running down the slope
module on_slope() {
    translate([0, Y_SLOPE, H_FULL]) rotate([-SLOPE_ANGLE, 0, 0]) children();
}

module ceiling() {
    color(wall_color)
        difference() {
            extrude_x(-T, W + T)
                polygon([[-T, H_FULL], [Y_SLOPE, H_FULL], [L + T, H_LOW],
                         [L + T, H_LOW + CT], [Y_SLOPE, H_FULL + CT], [-T, H_FULL + CT]]);
            on_slope() translate([WIN_X0, WIN_FROM_SLOPE_START, -1])
                cube([WIN_W, WIN_LEN, CT + 4]);
        }
    color([0.1, 0.45, 1, 0.8]) on_slope()
        translate([WIN_X0, WIN_FROM_SLOPE_START, 0]) cube([WIN_W, WIN_LEN, 1]);
}

module fixtures() {
    // tiled shelf (assumed 55 high)
    color("lightsteelblue") translate([0, L - 52, 0]) cube([W, 52, 55]);
    // bathtub, 70 deep (assumed 55 high, 40 deep basin cut-out)
    color("white") translate([0, L - 52 - 70, 0]) difference() {
        cube([W, 70, 55]);
        translate([5, 5, 10]) cube([W - 10, 60, 50]);
    }
    // wash basin: 46 deep, 55 wide, assumed 85 high
    color("white") translate([0, 55, 0]) hull() {
        translate([0, 0, 80]) cube([30, 55, 5]);
        translate([30, 27.5, 80]) cylinder(r = 16, h = 5, $fn = 40);
    }
    // basin pedestal
    color("white") translate([10, 70, 0]) cube([15, 25, 80]);
    // toilet: cistern 48 wide, bowl about 54 long
    color("white") {
        translate([102, 1, 0]) cube([48, 12, 80]);
        translate([126, 39, 0]) scale([1, 1.1, 1]) cylinder(r = 24, h = 40, $fn = 60);
    }
    // radiator 48 long, assumed 60 high
    color("dimgray") translate([W - 5, 53, 20]) cube([4, 48, 60]);
    // door leaf, open at 90 degrees, 70 wide
    color("sienna") translate([DOOR_X1, 0, 0]) cube([3, 71, DOOR_H]);
}

floor_slab();
fixtures();
walls();
ceiling();
