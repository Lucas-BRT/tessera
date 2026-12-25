// Ring over 4 boxes, tray, larger box on the ring. Must render EMPTY.
include <../tessera.scad>
H = 30; e = 0.01; L = outer(6);
module corner_stacks(z) for (cx = [0, 1], cy = [0, 1])
  translate([cx*(L + GAP) - G, cy*(L + GAP) - G, z]) connector([[1 - 2*cx, 1 - 2*cy]], stack = true);
module lower() for (i = [0, 1], j = [0, 1]) translate([i*30, j*30, 0]) box(3, 3, 3);
module R()  translate([0, 0, H + e]) ring(6, 6);
module Tr() translate([WALL + CLR_FIT, WALL + CLR_FIT, H + e + RING_FL + e]) tray(6, 6);
module top() translate([0, 0, H + RING_H + 2*e]) box(6, 6, 2);
module c1() corner_stacks(H - CT);
module c2() corner_stacks(H + e + RING_H - CT);
intersection() { lower(); c1(); }
intersection() { union() { lower(); c1(); } R(); }
intersection() { R(); c2(); }
intersection() { union() { lower(); c1(); R(); } Tr(); }
intersection() { union() { R(); c2(); Tr(); } top(); }
