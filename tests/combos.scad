// Comprehensive multi-piece collision checks for Tessera combinations.
// Every mode computes pairwise intersections of assembled parts and MUST
// produce an empty mesh ("Current top level object is empty.").
//
// Usage:
//   openscad -D 'combo="tower"'        -o /dev/null tests/fit_combos.scad
//   openscad -D 'combo="drawer"'       -o /dev/null tests/fit_combos.scad
//   openscad -D 'combo="bridge"'       -o /dev/null tests/fit_combos.scad
//   openscad -D 'combo="ergo_cluster"' -o /dev/null tests/fit_combos.scad
//   openscad -D 'combo="tower"' -D 'part_idx=0' -o part.stl tests/fit_combos.scad

use <../extras/ergonomics.scad>
include <../tessera.scad>

combo    = "tower";
part_idx = -1; // -1 = collision check; >=0 = export individual positioned part for rendering
e        = part_idx >= 0 ? 0 : 0.01; // avoid false coplanar 0-volume contacts in CGAL check

module maybe_export() {
    if (part_idx >= 0) {
        if (part_idx < $children) children(part_idx);
    } else {
        for (i = [0 : $children - 2])
            for (j = [i + 1 : $children - 1])
                intersection() {
                    children(i);
                    children(j);
                }
    }
}

// --- COMBO 1: 2x2 base + Q4 flat + fin spacer + ring(10,10) + tray + upper 10x10x5 box ---
module combo_tower() {
    maybe_export() {
        translate([G, G, 0])                 box(5, 5, 5, div_x = 1);
        translate([5*U + G, G, 0])           box(5, 5, 5, div_y = 1);
        translate([G, 5*U + G, 0])           box(5, 5, 5);
        translate([5*U + G, 5*U + G, 0])     box(5, 5, 5);
        translate([5*U, 5*U, 5*U - CT])      connector(Q4, stack = false);
        translate([0, 0, 5*U - CT])          connector([[ 1,  1]], stack = true);
        translate([10*U, 0, 5*U - CT])       connector([[-1,  1]], stack = true);
        translate([0, 10*U, 5*U - CT])       connector([[ 1, -1]], stack = true);
        translate([10*U, 10*U, 5*U - CT])    connector([[-1, -1]], stack = true);
        translate([5*U, 0, 5*U - CT])        connector(Q2, fins = ["-y"], fin_t = 4, fin_h = 22);
        translate([G, G, 5*U + e])           ring(10, 10);
        translate([G + WALL + CLR_FIT, G + WALL + CLR_FIT, 5*U + RING_FL + 2*e]) tray(10, 10);
        translate([0, 0, 6*U - CT + e])      connector([[ 1,  1]], stack = true);
        translate([10*U, 0, 6*U - CT + e])   connector([[-1,  1]], stack = true);
        translate([0, 10*U, 6*U - CT + e])   connector([[ 1, -1]], stack = true);
        translate([10*U, 10*U, 6*U - CT + e]) connector([[-1, -1]], stack = true);
        translate([G, G, 6*U + 2*e])         box(10, 10, 5, top_pegs = false, div_x = 1, div_y = 2);
    }
}

// --- COMBO 2: 15x10 asymmetric drawer grid (scoop + labeled + tall divided + back divided + Q2 + fin spacer) ---
module combo_drawer() {
    maybe_export() {
        translate([G, G, 0])                 box_scoop(5, 5, 5);
        translate([5*U + G, G, 0])           box_labeled(5, 5, 5);
        translate([10*U + G, G, 0])          box(5, 10, 5, div_y = 2);
        translate([G, 5*U + G, 0])           box(10, 5, 5, div_x = 1);
        translate([5*U, 0, 5*U - CT])        connector([[ 1,  1], [-1,  1]], stack = false);
        translate([10*U, 0, 5*U - CT])       connector([[ 1,  1], [-1,  1]], stack = false);
        translate([10*U, 10*U, 5*U - CT])    connector([[ 1, -1], [-1, -1]], stack = false);
        translate([0, 5*U, 5*U - CT])        connector([[ 1,  1], [ 1, -1]], stack = false);
        // Fin spacer on back-left/right junction (box 3 at 0..10U, y=5..10U -> corner at (10U,10U) already used; put fin on Q2 at (10U, 0)!)
        translate([15*U, 0, 5*U - CT])       connector([[-1,  1]], fins = ["+x"], fin_t = 5, fin_h = 20);
        translate([15*U, 10*U, 5*U - CT])    connector([[-1, -1]], fins = ["+x"], fin_t = 5, fin_h = 20);
    }
}

// --- COMBO 3: 15x5 bridge (base -> ring -> tray -> 3 upper boxes joined side-by-side) ---
module combo_bridge() {
    maybe_export() {
        translate([G, G, 0])                 box(15, 5, 5, div_x = 2);
        translate([0, 0, 5*U - CT])          connector([[ 1,  1]], stack = true);
        translate([15*U, 0, 5*U - CT])       connector([[-1,  1]], stack = true);
        translate([0, 5*U, 5*U - CT])        connector([[ 1, -1]], stack = true);
        translate([15*U, 5*U, 5*U - CT])     connector([[-1, -1]], stack = true);
        translate([G, G, 5*U + e])           ring(15, 5);
        translate([G + WALL + CLR_FIT, G + WALL + CLR_FIT, 5*U + RING_FL + 2*e]) tray(15, 5);
        translate([0, 0, 6*U - CT + e])      connector([[ 1,  1]], stack = true);
        translate([15*U, 0, 6*U - CT + e])   connector([[-1,  1]], stack = true);
        translate([0, 5*U, 6*U - CT + e])    connector([[ 1, -1]], stack = true);
        translate([15*U, 5*U, 6*U - CT + e]) connector([[-1, -1]], stack = true);
        translate([G, G, 6*U + 2*e])         box_scoop(5, 5, 3);
        translate([5*U + G, G, 6*U + 2*e])   box_labeled(5, 5, 3);
        translate([10*U + G, G, 6*U + 2*e])  box(5, 5, 3, top_pegs = false);
        translate([5*U, 0, 9*U - CT + 2*e])  connector([[ 1,  1], [-1,  1]], stack = false);
        translate([10*U, 0, 9*U - CT + 2*e]) connector([[ 1,  1], [-1,  1]], stack = false);
    }
}

// --- COMBO 4: Ergonomic 2-tier stack (divided 10x5x5 base + scooped 10x5x5 top) ---
module combo_ergo_cluster() {
    maybe_export() {
        translate([G, G, 0])                 box(10, 5, 5, div_x = 1);
        translate([0, 0, 5*U - CT])          connector([[ 1,  1]], stack = true);
        translate([10*U, 0, 5*U - CT])       connector([[-1,  1]], stack = true);
        translate([0, 5*U, 5*U - CT])        connector([[ 1, -1]], stack = true);
        translate([10*U, 5*U, 5*U - CT])     connector([[-1, -1]], stack = true);
        translate([G, G, 5*U + e])           box_scoop(10, 5, 5, top_pegs = false);
    }
}

if (combo == "tower")        combo_tower();
if (combo == "drawer")       combo_drawer();
if (combo == "bridge")       combo_bridge();
if (combo == "ergo_cluster") combo_ergo_cluster();
