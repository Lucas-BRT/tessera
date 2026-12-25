// Interference test: box_scoop(5, 5, 4) with front scoop + bottom stamp + label pocket
// mating with connector(Q4, stack=true), connector(Q2), and a stacked upper box(5, 5, 2).
// Must render EMPTY ("Current top level object is empty").
// Controls: -D shift_upper=0.6 or -D shift_plate=0.5 must NOT be empty.
include <../tessera.scad>
use <../extras/ergonomics.scad>

shift_upper = 0;
shift_plate = 0;
H = 4 * U;
e = 0.01;

module lower() {
    for (i = [0, 1], j = [0, 1])
        translate([i * 5 * U, j * 5 * U, 0])
            box_scoop(5, 5, 4, scoop = true, stamp = true, label_h = 9);
}

module upper() {
    for (i = [0, 1], j = [0, 1])
        translate([i * 5 * U + shift_upper, j * 5 * U, H + e])
            box(5, 5, 2);
}

module conns() {
    translate([5 * U - G + shift_plate, 5 * U - G, H - CT]) connector(Q4, stack = true); // centre: stack
    translate([5 * U - G, -G, H - CT]) connector(Q2);                                    // front edge: flat
}

intersection() { lower(); conns(); }
intersection() { union() { lower(); conns(); } upper(); }
