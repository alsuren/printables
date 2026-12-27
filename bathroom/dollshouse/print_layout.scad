// Print bed layout for the Bambu A1 mini (180 x 180 mm). Uses the exported STLs.
BED = 180;
module at(x, y, minx, miny) { translate([x - minx, y - miny, 0]) children(); }

color([0.9, 0.9, 0.9]) translate([0, 0, -0.5]) cube([BED, BED, 0.5]);
at(5, 5, -1.5, -1.5) color("tan") import("shell.stl");
at(87, 5, -1.5, -115.48) color("lightskyblue") import("ceiling.stl");
at(5, 125, 0.2, 90.83) color("white") import("shelf.stl");
at(5, 149, 0.2, 61.67) color("white") import("tub.stl");
at(85, 127, 0.2, 22.92) color("white") import("basin.stl");
at(110, 127, 42.5, 0.2) color("white") import("toilet.stl");
at(140, 127, 62.42, 22.08) color("dimgray") import("radiator.stl");
