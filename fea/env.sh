# source fea/env.sh  -> FreeCAD flatpak provides FreeCADCmd, gmsh and ccx
T=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export FREECADCMD="flatpak run --filesystem=$T --command=FreeCADCmd org.freecad.FreeCAD"
export GMSH="flatpak run --filesystem=$T --command=gmsh org.freecad.FreeCAD"
export CCX="flatpak run --filesystem=$T --command=ccx org.freecad.FreeCAD"
