// Tessera — non-destructive ergonomic box extensions.
// Adds front finger scoops, bottom size stamps, and recessed label pockets
// without modifying tessera.scad or breaking stacking / connector compatibility.
// License: CC BY-SA 4.0 (see README.md).
//
// Usage:
//   - Standalone (OpenSCAD Customizer / CLI): select `part` below.
//   - As a library: `use <extras/ergonomics.scad>` (or `include` with -D part="none").

include <../tessera.scad>

/* [Preview / Export] */
part = "scoop"; // [none, scoop, labeled, both]

/* [Size in 10 mm units] */
nx = 5; // [2:22]
ny = 5; // [2:22]
nz = 4; // [2:22]

/* [Box Options] */
top_pegs = true;
div_x = 0; // [0:10]
div_y = 0; // [0:10]
rib_h = 0; // [0:1:8]

/* [Scoop] */
scoop_w = 0; // [0:1:180]  0 = auto (max safe width clear of corner bosses)
scoop_d = 0; // [0:1:100]  0 = auto (~45% of box height, clamped above floor/fillet/ribs)
scoop_r = 3; // [0:0.5:8]  corner rounding radius on the 45-deg U-profile

/* [Label & Stamp] */
stamp   = true;      // deboss "NxNxN" on bottom floor exterior (0.4 mm deep)
label_h = 9;         // [0, 6, 9, 12, 18]  front tape recess height in mm (0 = none)
label_w = 0;         // [0:1:200]  0 = auto (max width clear of outer corner radii)

/* [Hidden] */
CORNER_BOSS_REACH = PC + LOBE_R + CLR_FIT + BOSS; // 7.7 mm from outer face
SEAT_REACH        = PC + SEAT_R + 0.4;            // 6.45 mm from outer face (incl. elephant-foot relief)
STAMP_DEPTH       = 0.4;                          // 2 layers @ 0.2 mm
LABEL_DEPTH       = 0.4;                          // 2 layers @ 0.2 mm

// 2D grid-size stamp text, centred at origin (e.g. "5x5x4").
module size_stamp_2d(nx, ny, nz, text_size = 5) {
    text(str(nx, "x", ny, "x", nz), size = text_size,
         halign = "center", valign = "center",
         font = "Liberation Sans:style=Bold");
}

// Horizontal row helper: spaces children cleanly along +X by `pitch` mm.
module row_layout(pitch) {
    for (i = [0 : $children - 1])
        translate([i * pitch, 0, 0]) children(i);
}

// 2D scoop profile in the X-Z plane (45-deg chamfered U with rounded bottom corners).
// Prints upright with zero supports; top extends above H so rim corners stay crisp.
module scoop_profile_2d(w, d, H, r = 3) {
    z0 = H - d;
    c  = min(w * 0.35, d * 0.55, 8);
    rr = min(r, c * 0.6, w * 0.25);
    pts = [
        [-w/2,     H + 2],
        [-w/2,     z0 + c],
        [-w/2 + c, z0],
        [ w/2 - c, z0],
        [ w/2,     z0 + c],
        [ w/2,     H + 2]
    ];
    if (rr > 0.1)
        offset(r = rr) offset(delta = -rr) polygon(pts);
    else
        polygon(pts);
}

// Subtractable front (-y) recessed label pocket with a 45-deg top chamfer.
module label_pocket_cut(L, w, z0, h, d = LABEL_DEPTH) {
    // 2D cross-section in Y-Z rotated along X: flat bottom, flat face at y=d, 45-deg top ramp.
    translate([(L - w) / 2, 0, 0])
        rotate([90, 0, 90])
            linear_extrude(w)
                polygon([
                    [-EPS, z0],
                    [d,    z0],
                    [d,    z0 + h],
                    [-EPS, z0 + h + d + EPS]
                ]);
}

/* ======================================================================
   BOX_SCOOP — standard Tessera box with optional:
     - Rounded 45-deg front (-y) finger scoop (auto-clamped clear of bosses/floor/ribs)
     - Bottom exterior grid-size stamp ("5x5x4", 0.4 mm deep, mirrored)
     - Front (-y) recessed label pocket (0.4 mm deep, 45-deg top chamfer)
   Preserves 100% compatibility with Tessera connectors and stacking.
   ====================================================================== */
module box_scoop(nx = 5, ny = 5, nz = 4, top_pegs = true,
                 div_x = 0, div_y = 0, rib_h = 0, rib_s = 50, rib_t = 1.2,
                 scoop = true, scoop_w = 0, scoop_d = 0, scoop_r = 3, scoop_margin = 1.0,
                 stamp = true, label_h = 0, label_w = 0) {
    L = outer(nx);
    W = outer(ny);
    H = nz * U;

    // Safe scoop bounds (stay clear of top corner bosses and inner floor fillet / ribs).
    max_sw = max(0, L - 2 * (CORNER_BOSS_REACH + scoop_margin));
    sw     = scoop ? (scoop_w > 0 ? min(scoop_w, max_sw) : max_sw) : 0;

    min_sz = FLOOR + max(FILLET, rib_h) + 0.4;
    max_sd = max(0, H - min_sz);
    sd     = scoop ? (scoop_d > 0 ? min(scoop_d, max_sd) : min(max_sd, H * 0.45)) : 0;
    use_scoop = scoop && (sw >= 4) && (sd >= 4);

    // Safe bottom stamp bounds (stay clear of the 4 conical corner seats).
    stamp_txt = str(nx, "x", ny, "x", nz);
    safe_st_w = L - 2 * (SEAT_REACH + 1.0);
    safe_st_h = W - 2 * (SEAT_REACH + 1.0);
    st_size   = min(6.0, safe_st_w / (len(stamp_txt) * 0.85), safe_st_h * 0.7);
    use_stamp = stamp && (safe_st_w >= 8) && (safe_st_h >= 6) && (st_size >= 2.2);

    // Safe front label pocket bounds (clear of outer corner radii and scoop if present).
    max_lw  = max(0, L - 2 * (R_OUT + 1.0));
    lw      = label_h > 0 ? (label_w > 0 ? min(label_w, max_lw) : max_lw) : 0;
    lbl_top = use_scoop ? (H - sd - 1.5) : (H - CT - 1.0);
    lbl_bot = max(FLOOR, 2.0);
    use_lbl = (label_h > 0) && (lw >= 8) && (lbl_top - lbl_bot >= label_h + LABEL_DEPTH);
    lbl_z0  = use_lbl ? (lbl_bot + (lbl_top - lbl_bot - label_h) / 2) : 0;

    difference() {
        box(nx, ny, nz, top_pegs = top_pegs,
            div_x = div_x, div_y = div_y,
            rib_h = rib_h, rib_s = rib_s, rib_t = rib_t);

        if (use_scoop)
            translate([L/2, WALL + EPS, 0])
                rotate([90, 0, 0])
                    linear_extrude(WALL + 1 + EPS)
                        scoop_profile_2d(sw, sd, H, scoop_r);

        if (use_stamp)
            translate([L/2, W/2, -EPS])
                linear_extrude(STAMP_DEPTH + EPS)
                    mirror([1, 0, 0])
                        size_stamp_2d(nx, ny, nz, st_size);

        if (use_lbl)
            label_pocket_cut(L, lw, lbl_z0, label_h, LABEL_DEPTH);
    }
}

// Convenience wrapper for a closed-front labeled bin with bottom size stamp.
module box_labeled(nx = 5, ny = 5, nz = 4, top_pegs = true,
                   div_x = 0, div_y = 0, rib_h = 0, rib_s = 50, rib_t = 1.2,
                   label_h = 12, label_w = 0, stamp = true) {
    box_scoop(nx = nx, ny = ny, nz = nz, top_pegs = top_pegs,
              div_x = div_x, div_y = div_y, rib_h = rib_h, rib_s = rib_s, rib_t = rib_t,
              scoop = false, stamp = stamp, label_h = label_h, label_w = label_w);
}

// Standalone preview / export entry point.
if (part == "scoop") {
    box_scoop(nx, ny, nz, top_pegs = top_pegs, div_x = div_x, div_y = div_y,
              rib_h = rib_h, scoop_w = scoop_w, scoop_d = scoop_d, scoop_r = scoop_r,
              stamp = stamp, label_h = label_h, label_w = label_w);
} else if (part == "labeled") {
    box_labeled(nx, ny, nz, top_pegs = top_pegs, div_x = div_x, div_y = div_y,
                rib_h = rib_h, label_h = label_h > 0 ? label_h : 12, label_w = label_w,
                stamp = stamp);
} else if (part == "both") {
    row_layout(outer(nx) + 6) {
        box_scoop(nx, ny, nz, top_pegs = top_pegs, div_x = div_x, div_y = div_y,
                  rib_h = rib_h, scoop_w = scoop_w, scoop_d = scoop_d, scoop_r = scoop_r,
                  stamp = stamp, label_h = label_h, label_w = label_w);
        box_labeled(nx, ny, nz, top_pegs = top_pegs, div_x = div_x, div_y = div_y,
                    rib_h = rib_h, label_h = label_h > 0 ? label_h : 12, label_w = label_w,
                    stamp = stamp);
    }
}
