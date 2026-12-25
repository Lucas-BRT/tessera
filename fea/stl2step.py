# FreeCADCmd: faceted STL -> refined B-rep solid -> STEP. Args via env IN, OUT.
import os, Mesh, Part
m = Mesh.Mesh(os.environ['IN'])
s = Part.Shape(); s.makeShapeFromMesh(m.Topology, 0.01)
solid = Part.makeSolid(Part.makeShell(s.Faces)).removeSplitter()
print('valid', solid.isValid(), 'faces', len(solid.Faces), 'volume', round(solid.Volume, 1))
solid.exportStep(os.environ['OUT'])
