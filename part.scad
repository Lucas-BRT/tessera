// Tessera — single-part entry point (OpenSCAD Customizer / CLI -D overrides).
include <tessera.scad>

/* [Part] */
part = "box"; // [box, box_open, ring, tray, connector]

/* [Size in 10 mm units (max 22 = 220 mm)] */
nx = 5; // [2:22]
ny = 5; // [2:22]
nz = 5; // [2:22]

/* [Box dividers] */
div_x = 0; // [0:10]
div_y = 0; // [0:10]

/* [Floor ribs] */
rib_h = 0;   // [0:1:8]  0 = flat floor; 5 recommended from 150 mm footprints
rib_s = 50;  // [20:5:100]

/* [Connector] */
corners = 4;   // [1, 2, 4]
stack = false; // cones for the box above
fin_side = "none"; // [none, -x, +x, -y, +y, -x-y]
fin_t = 3;     // [1:0.5:9]
fin_h = 20;    // [5:1:100]

/* [Hidden] */
fins = fin_side == "none" ? [] : fin_side == "-x-y" ? ["-x", "-y"] : [fin_side];
// a fin sits on the outside of the assembly, so drop quadrants beyond it
ok = [for (p = Q4) if (!((p[0] < 0 && has_fin(fins, "-x")) ||
                         (p[0] > 0 && has_fin(fins, "+x")) ||
                         (p[1] < 0 && has_fin(fins, "-y")) ||
                         (p[1] > 0 && has_fin(fins, "+y")))) p];
q = fins == [] ? (corners == 4 ? Q4 : corners == 2 ? Q2 : Q1)
    : [for (i = [0 : min(corners, len(ok)) - 1]) ok[i]];

if (part == "box")       box(nx, ny, nz, div_x = div_x, div_y = div_y, rib_h = rib_h, rib_s = rib_s);
else if (part == "box_open") box(nx, ny, nz, top_pegs = false, div_x = div_x, div_y = div_y, rib_h = rib_h, rib_s = rib_s);
else if (part == "ring") ring(nx, ny);
else if (part == "tray") tray(nx, ny);
else if (part == "connector") {
    // print as installed; with fins, upside down so the fin stands up
    if (fins == []) connector(q, stack);
    else translate([0, 0, PLATE_T]) rotate([180, 0, 0]) connector(q, false, fins, fin_t, fin_h);
}
