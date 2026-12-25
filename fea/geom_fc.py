# FreeCADCmd: structural model of a Tessera box as a clean B-rep -> STEP.
# Walls, floor, rounded corners and the inner floor fillet, as in tessera.scad.
# Corner pockets, pegs, seats and bosses are left out: they are local
# features that do not change floor bending or wall buckling.
# Env: NX NY NZ FLOOR QUARTER(0/1) OUT, optional RIB_H RIB_T RIB_S (floor ribs)
import os, Part, FreeCAD as App

U, GAP, WALL, R_OUT, FILLET = 10.0, 0.4, 1.6, 3.5, 1.5
R_IN = R_OUT - WALL
nx, ny, nz = (int(os.environ[k]) for k in ('NX', 'NY', 'NZ'))
floor = float(os.environ['FLOOR'])
L, W, H = nx*U - GAP, ny*U - GAP, nz*U


def vertical_edges(shape):
    return [e for e in shape.Edges
            if abs(e.Vertexes[0].Point.x - e.Vertexes[1].Point.x) < 1e-6
            and abs(e.Vertexes[0].Point.y - e.Vertexes[1].Point.y) < 1e-6]


outer = Part.makeBox(L, W, H)
outer = outer.makeFillet(R_OUT, vertical_edges(outer))
inner = Part.makeBox(L - 2*WALL, W - 2*WALL, H, App.Vector(WALL, WALL, floor))
inner = inner.makeFillet(R_IN, vertical_edges(inner))
bottom = [e for e in inner.Edges if all(abs(v.Point.z - floor) < 1e-6 for v in e.Vertexes)]
inner = inner.makeFillet(FILLET, bottom)
body = outer.cut(inner)
# optional grid of ribs standing on the floor, inside the box
rib_h = float(os.environ.get('RIB_H', 0))
if rib_h > 0:
    rib_t, rib_s = float(os.environ.get('RIB_T', 1.2)), float(os.environ.get('RIB_S', 50))
    ribs = []
    for axis, span, other in ((0, L, W), (1, W, L)):
        n = round(span/rib_s) - 1
        for k in range(1, n + 1):
            c = k*span/(n + 1) - rib_t/2
            if axis == 0:   # rib across Y, at x = c
                ribs.append(Part.makeBox(rib_t, other - 2*WALL, rib_h + 0.01, App.Vector(c, WALL, floor - 0.01)))
            else:
                ribs.append(Part.makeBox(other - 2*WALL, rib_t, rib_h + 0.01, App.Vector(WALL, c, floor - 0.01)))
    for r in ribs:
        body = body.fuse(r)
if os.environ.get('QUARTER') == '1':
    body = body.common(Part.makeBox(L/2, W/2, H + 1))
body = body.removeSplitter()
print('valid', body.isValid(), 'volume_cm3', round(body.Volume/1000, 3), 'faces', len(body.Faces))
body.exportStep(os.environ['OUT'])
