// Side-by-side + stacking. Must render EMPTY ("Current top level object is empty").
// Controls: -D shift_upper=0.6 or -D shift_plate=0.5 must NOT be empty.
include <../tessera.scad>
shift_upper = 0; shift_plate = 0;
H = 30; e = 0.01;
module lower() for (i = [0, 1], j = [0, 1]) translate([i*30, j*30, 0]) box(3, 3, 3);
module upper() for (i = [0, 1], j = [0, 1]) translate([i*30 + shift_upper, j*30, H + e]) box(3, 3, 2);
module conns() {
  translate([30 - G + shift_plate, 30 - G, H - CT]) connector(Q4, stack = true);  // centre: stack
  translate([30 - G, -G, H - CT]) connector(Q2);                                  // front edge: flat
  translate([-G, 30 - G, H - CT]) rotate([0, 0, -90]) connector(Q2, fins = ["-y"], fin_t = 5); // left edge + spacer
}
intersection() { lower(); conns(); }
intersection() { union() { lower(); conns(); } upper(); }
