// Tessera — open, parametric, stackable box & drawer-organizer system.
// 10 mm grid. Tuned for PETG, 0.4 mm nozzle, 220x220x220 mm build volume.
// License: CC BY-SA 4.0 (see README.md).
//
// The system in brief:
// - Boxes have rounded corners. Each top corner has a shallow rounded pocket
//   with a short peg concentric to the corner arc. The peg ends just below
//   the rim, so nothing sticks out.
// - A rounded connector plate drops into the pockets of 1, 2 or 4
//   neighbouring boxes, over their pegs, and locks them side by side.
// - A "stack" connector adds a 45-degree cone above each peg. The cone keys
//   into a matching conical seat under the corner of the box above, so stacks
//   self-centre and every seat prints without support.

/* ---------- grid & build volume ---------- */
U        = 10;     // grid unit (mm)
MAX_U    = 22;     // 22 x 10 mm = 220 mm build volume per axis
GAP      = 0.4;    // total gap between neighbouring boxes
G        = GAP/2;  // junction -> box face

/* ---------- body ---------- */
WALL     = 1.6;    // 4 perimeters @ 0.4
FLOOR    = 1.6;    // 8 layers @ 0.2
R_OUT    = 3.5;    // outer vertical corner radius
R_IN     = R_OUT - WALL;
FILLET   = 1.5;    // floor-to-wall fillet inside (must be <= R_IN)

/* ---------- connector system (PETG fits) ---------- */
CT       = 1.6;    // pocket depth
PLATE_T  = CT - 0.1;
PC       = R_OUT;  // peg centre from each outer face = centre of the corner arc
PEG_D    = 3.0;
PEG_H    = CT - 0.2;           // peg tip stays 0.2 mm below the rim
CLR_HOLE = 0.2;    // radial clearance peg -> hole (PETG oozes: keep >= 0.15)
CLR_FIT  = 0.2;    // clearance plate -> pocket, tray -> ring, per side
HOLE_D   = PEG_D + 2*CLR_HOLE;
LOBE_R   = HOLE_D/2 + 1.1;     // plate radius around each hole
P        = G + PC;             // hole centre from the junction, per axis
BOSS     = 1.2;    // solid material around pockets and seats

CONE_R   = 2.4;    // stack cone: base radius on the plate top
CONE_H   = 1.8;    //             height (45 degrees)
SEAT_CLR = 0.25;   // horizontal clearance cone -> seat
SEAT_R   = CONE_R - 0.1 + SEAT_CLR;  // seat radius at the box bottom (plate top is 0.1 below the rim)
SEAT_H   = 2.0;

/* ---------- ring & tray ---------- */
RING_H   = U;
RING_FL  = 5;      // flange height = tray ledge
RING_FW  = PC + SEAT_R + BOSS; // flange width, holds the corner seats
TRAY_T   = 2;

EF_CHAMFER = 0.25;  // first-layer anti-elephant-foot chamfer on connectors (PETG)
FIN_CLR    = 0.15;  // clearance from drawer spacer fin to box outer face (PETG)

$fn = 40;
EPS = 0.01;

function outer(n) = n*U - GAP;
function has_fin(fins, s) = len([for (f = fins) if (f == s) 1]) > 0;

module check_size(nx, ny, nz = 2) {
    assert(nx >= 2 && ny >= 2, "minimum footprint is 2 x 2 units (20 mm)");
    assert(nx <= MAX_U && ny <= MAX_U && nz <= MAX_U,
           str("max ", MAX_U, " units (", MAX_U*U, " mm) per axis"));
}

module rrect(L, W, r) { translate([r, r]) offset(r = r) square([L - 2*r, W - 2*r]); }

// Children in the local frame of each corner: corner at origin, +x/+y inward.
module at_corners(L, W) {
    for (cx = [0, 1], cy = [0, 1])
        translate([cx*L, cy*W, 0]) mirror([cx, 0, 0]) mirror([0, cy, 0]) children();
}

/* ---------- 2D shapes, corner-local frame (junction at [-G, -G]) ---------- */
// Footprint of the largest (4-way) plate around a junction.
module plate4_2d() {
    translate([-G, -G]) hull() for (sx = [-1, 1], sy = [-1, 1]) translate([sx*P, sy*P]) circle(r = LOBE_R);
}
module pocket_2d() { offset(delta = CLR_FIT) plate4_2d(); }
module boss_2d()   { offset(r = BOSS) pocket_2d(); }

/* ---------- corner features (corner-local frame) ---------- */
module top_boss(H) {
    hull() {
        translate([0, 0, H - CT - BOSS]) linear_extrude(CT + BOSS) boss_2d();
        // 45-degree taper down to the peg axis: prints without support
        translate([PC, PC, H - CT - BOSS - (P + LOBE_R + CLR_FIT + BOSS - PC)]) cylinder(r = EPS, h = EPS);
    }
}
module top_pocket(H) { translate([0, 0, H - CT]) linear_extrude(CT + 1) pocket_2d(); }
module top_peg(H)    { translate([PC, PC, H - CT - EPS]) cylinder(d = PEG_D, h = PEG_H + EPS, $fn = 28); }
module bottom_boss() { translate([PC, PC, 0]) cylinder(r = SEAT_R + BOSS, h = SEAT_H + BOSS); }
module bottom_seat() {
    translate([PC, PC, -EPS]) cylinder(r1 = SEAT_R + EPS, r2 = SEAT_R - SEAT_H, h = SEAT_H + EPS);
    translate([PC, PC, -EPS]) cylinder(r1 = SEAT_R + 0.4, r2 = SEAT_R, h = 0.4 + EPS); // elephant-foot relief
}

/* ---------- inner cavity with filleted floor ---------- */
module cavity(L, W, H) {
    c = WALL + R_IN;
    hull() for (x = [c, L - c], y = [c, W - c]) translate([x, y, 0]) {
        translate([0, 0, FLOOR + FILLET]) cylinder(r = R_IN, h = H);
        translate([0, 0, FLOOR + FILLET]) rotate_extrude()
            intersection() { translate([R_IN - FILLET, 0]) circle(r = FILLET); translate([0, -FILLET]) square([R_IN, 2*FILLET]); }
    }
}

/* ======================================================================
   BOX — nx, ny, nz in grid units.
   top_pegs=false: plain rim (top layer, nothing to connect above).
   div_x / div_y: number of internal dividers along X / Y.
   rib_h: floor ribs, height in mm (0 = none). Stiffens large floors:
   FEA on a 20x20 box on a ring with 5 kg shows 5 mm ribs every 50 mm cut
   floor sag from 2.5 to 0.8 mm for +3.7 % material (see fea/).
   rib_s: rib spacing (mm), rib_t: rib thickness.
   ====================================================================== */
module box(nx = 5, ny = 5, nz = 5, top_pegs = true, div_x = 0, div_y = 0,
           rib_h = 0, rib_s = 50, rib_t = 1.2) {
    check_size(nx, ny, nz);
    assert(nz >= 2, "boxes need nz >= 2 (20 mm)");
    L = outer(nx); W = outer(ny); H = nz*U;
    difference() {
        intersection() {
            linear_extrude(H) rrect(L, W, R_OUT);
            union() {
                difference() {
                    linear_extrude(H) rrect(L, W, R_OUT);
                    cavity(L, W, H + 1);
                }
                at_corners(L, W) { bottom_boss(); if (top_pegs) top_boss(H); }
                dividers(L, W, H, div_x, div_y);
                if (rib_h > 0) floor_ribs(L, W, rib_h, rib_s, rib_t);
            }
        }
        at_corners(L, W) { bottom_seat(); if (top_pegs) top_pocket(H); }
    }
    if (top_pegs) at_corners(L, W) top_peg(H);
}

// Ribs standing on the floor, evenly spaced (same layout as fea/geom_fc.py).
module floor_ribs(L, W, h, s, t) {
    nx = round(L/s) - 1; ny = round(W/s) - 1;
    if (nx > 0) for (k = [1:nx])
        translate([k*L/(nx + 1) - t/2, WALL, FLOOR - EPS]) cube([t, W - 2*WALL, h + EPS]);
    if (ny > 0) for (k = [1:ny])
        translate([WALL, k*W/(ny + 1) - t/2, FLOOR - EPS]) cube([L - 2*WALL, t, h + EPS]);
}

module dividers(L, W, H, div_x, div_y, t = 1.2) {
    dh = H - CT - 1;   // stay below the pockets / plates
    if (div_x > 0) {
        assert(L / (div_x + 1) >= t + 4, "too many div_x dividers for box width");
        for (i = [1:div_x])
            translate([i*L/(div_x + 1) - t/2, 0, 0]) cube([t, W, dh]);
    }
    if (div_y > 0) {
        assert(W / (div_y + 1) >= t + 4, "too many div_y dividers for box depth");
        for (j = [1:div_y])
            translate([0, j*W/(div_y + 1) - t/2, 0]) cube([L, t, dh]);
    }
}

/* ======================================================================
   RING — 10 mm frame that puts a larger footprint on an assembly of
   smaller boxes. Conical seats under its corners take stack connectors
   on the assembly's outer corners; a tray rests on its inner flange.
   ====================================================================== */
module ring(nx = 10, ny = 10) {
    check_size(nx, ny);
    assert(nx >= 4 && ny >= 4, "rings need at least 4 x 4 units");
    assert(sqrt(2)*(RING_FW + R_IN - PC) > LOBE_R + CLR_FIT + BOSS + R_IN,
           "RING_FW too narrow for corner bosses");
    L = outer(nx); W = outer(ny); H = RING_H;
    difference() {
        intersection() {
            linear_extrude(H) rrect(L, W, R_OUT);
            union() {
                linear_extrude(H) difference() {
                    rrect(L, W, R_OUT);
                    translate([WALL, WALL]) rrect(L - 2*WALL, W - 2*WALL, R_IN);
                }
                linear_extrude(RING_FL) difference() {
                    rrect(L, W, R_OUT);
                    translate([RING_FW, RING_FW]) rrect(L - 2*RING_FW, W - 2*RING_FW, R_IN);
                }
                at_corners(L, W) translate([0, 0, RING_FL - EPS]) linear_extrude(H - RING_FL + EPS) boss_2d();
            }
        }
        at_corners(L, W) { bottom_seat(); top_pocket(H); }
    }
    at_corners(L, W) top_peg(H);
}

/* ======================================================================
   TRAY — panel that drops into a ring and rests on its flange: a floor
   for whatever stands on the ring, or a lid when the ring is the top.
   ====================================================================== */
module tray(nx = 10, ny = 10, finger_hole = true) {
    check_size(nx, ny);
    assert(nx >= 4 && ny >= 4, "trays fit rings, which need at least 4 x 4 units");
    o = WALL + CLR_FIT;
    L = outer(nx) - 2*o;
    W = outer(ny) - 2*o;
    linear_extrude(TRAY_T) difference() {
        rrect(L, W, R_IN - CLR_FIT);
        // clear the ring's corner bosses
        at_corners(L, W) translate([-o, -o]) offset(delta = CLR_FIT) boss_2d();
        if (finger_hole) translate([L/2, W/2]) circle(d = 20, $fn = 48);
    }
}

/* ======================================================================
   CONNECTOR — rounded plate centred on a grid junction (origin), over
   the quadrants in q, e.g. Q2 = [[1,1],[-1,1]] = 2-way edge plate.
   stack=true adds a cone above each hole for the box above.
   fins: drawer spacers hanging down outside the assembly, e.g. ["-y"],
   fin_t = gap to fill (1..9 mm), fin_h = how far down.
   Print as modelled; connectors with fins print upside down.
   ====================================================================== */
Q1 = [[1, 1]];
Q2 = [[1, 1], [-1, 1]];
Q4 = [[1, 1], [-1, 1], [1, -1], [-1, -1]];

module connector(q = Q4, stack = false, fins = [], fin_t = 3, fin_h = 20) {
    t = PLATE_T;
    cs = [for (p = q) [p[0]*P, p[1]*P]];
    x0 = min([for (c = cs) c[0]]) - LOBE_R;  x1 = max([for (c = cs) c[0]]) + LOBE_R;
    y0 = min([for (c = cs) c[1]]) - LOBE_R;  y1 = max([for (c = cs) c[1]]) + LOBE_R;
    // a fin clears the box outer face (G off the junction) by FIN_CLR to avoid PETG rubbing
    fx0 = has_fin(fins, "-x") ? G - FIN_CLR - fin_t : x0;
    fx1 = has_fin(fins, "+x") ? -G + FIN_CLR + fin_t : x1;
    fy0 = has_fin(fins, "-y") ? G - FIN_CLR - fin_t : y0;
    fy1 = has_fin(fins, "+y") ? -G + FIN_CLR + fin_t : y1;
    if (len(fins) > 0)
        assert(fin_t >= 1 && fin_h <= max(20, fin_t * 12),
               "fin aspect ratio too slender for PETG interlayer strength");
    X0 = min(x0, fx0); XW = max(x1, fx1) - X0;
    Y0 = min(y0, fy0); YW = max(y1, fy1) - Y0;
    difference() {
        union() {
            // 0.25 mm first-layer chamfer around plate perimeter to absorb PETG elephant foot
            hull() {
                linear_extrude(EPS) offset(delta = -EF_CHAMFER) hull() for (c = cs) translate(c) circle(r = LOBE_R);
                translate([0, 0, EF_CHAMFER]) linear_extrude(t - EF_CHAMFER) hull() for (c = cs) translate(c) circle(r = LOBE_R);
            }
            if (len(fins) > 0) {
                // slab from fin to plate, inside the pockets (centre band of the plate)
                if (has_fin(fins, "-y")) translate([x0, fy0, 0]) cube([x1 - x0, (y0 + y1)/2 - fy0, t]);
                if (has_fin(fins, "+y")) translate([x0, (y0 + y1)/2, 0]) cube([x1 - x0, fy1 - (y0 + y1)/2, t]);
                if (has_fin(fins, "-x")) translate([fx0, y0, 0]) cube([(x0 + x1)/2 - fx0, y1 - y0, t]);
                if (has_fin(fins, "+x")) translate([(x0 + x1)/2, y0, 0]) cube([fx1 - (x0 + x1)/2, y1 - y0, t]);
            }
            if (has_fin(fins, "-y")) translate([X0, fy0, t - fin_h])              cube([XW, fin_t, fin_h]);
            if (has_fin(fins, "+y")) translate([X0, -G + FIN_CLR, t - fin_h])     cube([XW, fin_t, fin_h]);
            if (has_fin(fins, "-x")) translate([fx0, Y0, t - fin_h])              cube([fin_t, YW, fin_h]);
            if (has_fin(fins, "+x")) translate([-G + FIN_CLR, Y0, t - fin_h])     cube([fin_t, YW, fin_h]);
            if (stack) for (c = cs) translate([c[0], c[1], t - EPS])
                cylinder(r1 = CONE_R, r2 = CONE_R - CONE_H, h = CONE_H + EPS);
        }
        for (c = cs) {
            // anti-elephant-foot entry chamfer on hole bottom
            translate([c[0], c[1], -EPS])
                cylinder(d1 = HOLE_D + 2*EF_CHAMFER, d2 = HOLE_D, h = EF_CHAMFER + EPS, $fn = 28);
            if (stack) {
                // blind hole with 45-deg self-supporting conical roof (eliminates Ø3.4 mm flat bridge sag in PETG)
                translate([c[0], c[1], -1])
                    cylinder(d = HOLE_D, h = t + 1 + EPS, $fn = 28);
                translate([c[0], c[1], t - EPS])
                    cylinder(r1 = HOLE_D/2, r2 = EPS, h = HOLE_D/2 + EPS, $fn = 28);
            } else {
                translate([c[0], c[1], -1])
                    cylinder(d = HOLE_D, h = t + 2, $fn = 28);
            }
        }
    }
}
