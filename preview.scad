include <tessera.scad>
for (i=[0,1], j=[0,1]) color([0.30+0.1*i,0.55,0.75-0.1*j]) translate([i*30, j*30, 0]) box(3,3,3, div_x = i);
color("orange") { translate([30-GAP/2, 30-GAP/2, 30-CT]) connector(Q4);
  translate([30-GAP/2, -GAP/2, 30-CT]) connector(Q2, fins = ["-y"], fin_t = 3, fin_h = 20); }
color("seagreen") translate([0,0,42]) ring(6,6);
color("khaki") translate([WALL+CLR_FIT, WALL+CLR_FIT, 47+12]) tray(6,6);
color([0.4,0.6,0.8]) translate([0,0,80]) box(6,6,3);
