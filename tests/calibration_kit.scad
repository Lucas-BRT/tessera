// Tessera — fast-printing PETG fit & clearance calibration kit.
// Prints flat with zero supports and no overhangs > 45 deg.
// Footprint (part="all"): ~76 x 48 x 20 mm.
// License: CC BY-SA 4.0 (see README.md).
//
// Usage (OpenSCAD Customizer or CLI -D overrides):
//   part = "all"        -> two 2x2x2 boxes + 4 clearance Q2 connectors + 1 stack Q2 + peg coupon strip
//   part = "boxes"      -> two 2x2x2 boxes to test side-by-side joining and vertical stacking
//   part = "connectors" -> 4 clearance-delta Q2 connectors (-5, 0, +5, +10) + 1 nominal stack Q2
//   part = "strip"      -> 4-station peg-hole clearance coupon strip
//
// Labels represent clearance deltas in hundredths of a mm (0.01 mm):
//   "-5"  = -0.05 mm  (tighter)
//   "0"   =  0.00 mm  (nominal tessera.scad defaults)
//   "+5"  = +0.05 mm  (looser)
//   "+10" = +0.10 mm  (loosest)
//   "S"   =  0.00 mm  (nominal stack connector with 45-deg cones)

include <../tessera.scad>

/* [Part] */
part = "all"; // [all, boxes, connectors, strip]

/* [Calibration Deltas (mm)] */
deltas = [-0.05, 0.00, 0.05, 0.10];
labels = ["-5", "0", "+5", "+10"];

/* [Layout & Engraving] */
label_depth = 0.4; // 2 layers @ 0.2 mm
box_gap     = 6.0;
conn_pitch  = 15.5;

/* [Hidden] */
STRIP_T = 2.0;
STATION_W = 14.0;
STRIP_W = len(deltas) * STATION_W + 4;
STRIP_D = 13.0;

// 2-way (Q2) connector adjusted by clearance delta `d` on both CLR_HOLE and CLR_FIT.
// Hole centres stay locked to P so every connector drops into standard Tessera boxes.
// A positive delta enlarges HOLE_D and shrinks outer LOBE_R (looser fit).
module cal_connector_q2(d = 0, label = "", stack = false) {
    clr_hole_i = CLR_HOLE + d;
    hole_d_i   = PEG_D + 2 * clr_hole_i;
    lobe_r_i   = LOBE_R - d;
    assert(lobe_r_i > hole_d_i / 2 + 0.6, "clearance delta leaves insufficient wall around hole");

    cs = [[-P, P], [P, P]];
    difference() {
        union() {
            linear_extrude(PLATE_T) hull() for (c = cs) translate(c) circle(r = lobe_r_i);
            if (stack) for (c = cs) translate([c[0], c[1], PLATE_T - EPS])
                cylinder(r1 = CONE_R, r2 = CONE_R - CONE_H, h = CONE_H + EPS);
        }
        // Stack: cone caps the hole. Flat: through hole.
        for (c = cs) translate([c[0], c[1], -1])
            cylinder(d = hole_d_i, h = stack ? PLATE_T + 1 : PLATE_T + 2, $fn = 28);
        // Bottom-face debossed label (mirrored in X so it reads normally when flipped).
        if (label != "")
            translate([0, P, -EPS])
                linear_extrude(label_depth + EPS)
                    mirror([1, 0, 0])
                        rotate([0, 0, 90])
                            text(label, size = 1.9, halign = "center", valign = "center",
                                 font = "Liberation Sans:style=Bold");
    }
}

// Flat 4-station peg-hole coupon strip with big, top-readable debossed labels.
// Press a box corner peg onto each station to find the ideal CLR_HOLE in seconds.
module cal_strip() {
    difference() {
        linear_extrude(STRIP_T) rrect(STRIP_W, STRIP_D, 2.0);
        for (i = [0 : len(deltas) - 1]) {
            cx = 2 + STATION_W * (i + 0.5);
            hole_d_i = PEG_D + 2 * (CLR_HOLE + deltas[i]);
            // Peg test hole
            translate([cx, 4.2, -1]) cylinder(d = hole_d_i, h = STRIP_T + 2, $fn = 28);
            // Crisp top-face label
            translate([cx, 9.6, STRIP_T - label_depth])
                linear_extrude(label_depth + EPS)
                    text(labels[i], size = 3.2, halign = "center", valign = "center",
                         font = "Liberation Sans:style=Bold");
        }
    }
}

module cal_boxes() {
    box(2, 2, 2);
    translate([outer(2) + box_gap, 0, 0]) box(2, 2, 2);
}

module cal_connectors() {
    for (i = [0 : len(deltas) - 1])
        translate([i * conn_pitch + P + LOBE_R, -P + LOBE_R, 0])
            cal_connector_q2(deltas[i], labels[i], stack = false);
    // Nominal stack connector (with 45-deg cones)
    translate([len(deltas) * conn_pitch + P + LOBE_R, -P + LOBE_R, 0])
        cal_connector_q2(0, "S", stack = true);
}

if (part == "boxes") {
    cal_boxes();
} else if (part == "connectors") {
    cal_connectors();
} else if (part == "strip") {
    cal_strip();
} else {
    // Compact single-plate layout (~76 x 48 x 20 mm)
    cal_strip();
    translate([0, STRIP_D + 4, 0]) cal_connectors();
    translate([(STRIP_W - (2 * outer(2) + box_gap)) / 2, STRIP_D + 4 + 2 * LOBE_R + 6, 0]) cal_boxes();
}
