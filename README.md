# Tessera

**Open, parametric, stackable 3D-printable modular boxes and drawer organizers**, designed in OpenSCAD on a **10 mm grid** and tuned for **PETG**, a **0.4 mm nozzle**, and a **220 × 220 × 220 mm** build volume.

![Tessera modular assembly preview in black PETG](docs/img/preview_assembly.png)

> Tessera is an independent, original geometry design (`CC BY-SA 4.0`). It shares only the general idea of modular grid-based boxes with other organizer ecosystems. No screws, magnets, or extra hardware are required for the core system.

---

## Features

- **10 mm parametric grid:** outside dimensions are `n × 10 mm − 0.4 mm`, leaving a consistent `0.4 mm` clearance between neighbouring boxes.
- **Flush side-by-side locking:** rounded `1-`, `2-`, and `4-corner` connector plates drop into corner pockets over Ø3 mm pegs and sit flush below the rim.
- **Self-centering stacking:** `stack` connectors add a 45° cone above each peg that keys into matching conical seats (with `0.4 mm` elephant-foot relief) beneath the box above.
- **Support-free geometry:** box bodies, rings, trays, and `top_boss` tapers print without supports (`≤ 45°` overhangs). Fin-spacer connectors print upside down.
- **Adapter rings & trays:** a 10 mm `ring` bridges a larger footprint over a group of smaller boxes; a 2 mm `tray` sits on its inner flange as a floor or lid.
- **FEA-backed floor ribs:** optional floor ribs (`rib_h`, `rib_s`, `rib_t`) stiffen large footprints with minimal material — on a `20×20×10` box carrying 5 kg on a ring, 5 mm ribs every 50 mm cut floor sag from `2.5 mm` to `0.79 mm` for `+3.7%` material.
- **Drawer spacers:** connectors with outer spacer fins (`1–9 mm` in `0.5 mm` steps) take up leftover drawer gap.
- **Ergonomic add-ons (`extras/ergonomics.scad`):** non-destructive wrappers for a 45° rounded front finger scoop, bottom grid-size stamp, and front label-tape pocket.
- **Watertight & tested:** all 63 starter STLs are manifold with zero degenerate triangles, and an automated OpenSCAD test suite verifies clearances and negative controls.

---

## Previews (Simulated Black PETG)

![Multiple verified Tessera combinations in black PETG](docs/img/preview_combos.png)

| Ergonomic Variants (`extras/ergonomics.scad`) | PETG Calibration Kit (`tests/calibration_kit.scad`) |
|---|---|
| ![Ergonomic scoop and label variants](docs/img/preview_ergonomics.png) | ![PETG fit calibration kit](docs/img/preview_calibration.png) |

---

## Parts & Parametric Limits

All core parts are generated via [`part.scad`](part.scad) (OpenSCAD Customizer or CLI):

| Part | Description | Size Limits (units) |
|---|---|---|
| `box` | Stackable box with optional `div_x` / `div_y` dividers and `rib_h` floor ribs | `2–22 × 2–22 × 2–22` |
| `box_open` | Box with plain rim (no top pockets or pegs) | `2–22 × 2–22 × 2–22` |
| `ring` | 10 mm adapter frame with conical bottom seats and top corner pockets | `4–22 × 4–22` |
| `tray` | 2 mm floor/lid panel resting on a ring's inner flange | `4–22 × 4–22` |
| `connector` | `corners = 1 / 2 / 4`, `stack = true/false`, or drawer spacer (`fin_side`, `fin_t`, `fin_h`) | — |

> A `22`-unit part is `219.6 mm` wide, leaving no margin for a brim or skirt on a `220 mm` bed. Keep parts `≤ 21` units if your printer needs bed margin.

### Key PETG Parameters (`tessera.scad`)

| Parameter | Default | Purpose |
|---|---|---|
| `U` | `10 mm` | Base grid unit |
| `GAP` | `0.4 mm` | Total spacing between adjacent boxes |
| `WALL` / `FLOOR` | `1.6 mm` | 4 perimeters @ 0.4 mm / 8 layers @ 0.2 mm |
| `R_OUT` / `FILLET` | `3.5 mm` / `1.5 mm` | Outer vertical corner radius / internal floor fillet |
| `PEG_D` / `CLR_HOLE` | `3.0 mm` / `0.2 mm` | Peg diameter & radial clearance for PETG oozing |
| `CLR_FIT` | `0.2 mm` | Plate-to-pocket and tray-to-ring clearance per side |
| `SEAT_CLR` | `0.25 mm` | Horizontal clearance from stack cone to bottom seat |

---

## Quick Start

### 1. Calibrate PETG Fit First

Print the compact fit kit (`~76 × 48 × 20 mm`) before committing to large boxes:

```bash
openscad -o calibration_kit.stl tests/calibration_kit.scad
```

It includes two `2×2×2` test boxes, four `Q2` clearance-delta connectors (`-0.05`, `0.00`, `+0.05`, `+0.10 mm`), one nominal `Q2` stack connector, and a 4-station debossed test strip (`-5`, `0`, `+5`, `+10`).

### 2. Export STLs

Pre-exported starter STLs live in [`stl/`](stl/) (`50/100/150/200 mm` footprints, ribbed `_n5` variants from `150 mm`, rings, trays, and connectors).

To regenerate the full bundle or a single custom part:

```bash
# Full starter bundle -> stl/
./export.sh

# Single custom part: <part> <nx> <ny> <nz> [extra -D flags...]
./export.sh box 3 7 4
./export.sh box 15 15 10 -D rib_h=5 -D div_x=2
./export.sh connector 2 2 1 -D corners=2 -D 'fin_side="-y"' -D fin_t=5

# Using OpenSCAD Flatpak
OPENSCAD="flatpak run --filesystem=$PWD org.openscad.OpenSCAD" ./export.sh
```

### 3. Follow the PETG Print Guide

See [`docs/PRINT_GUIDE.md`](docs/PRINT_GUIDE.md) for recommended Orca/Prusa/Bambu slicer profiles (Arachne wall generator, 30–50% cooling, PEI release, layer height, perimeters, infill), 220×220 bed plate-packing recipes (`Plates A–K`), and a fit troubleshooting table.

---

## Interactive Web Viewers & FEA

Serve the repository locally and open the Three.js viewers (orbit, explode slider, part filters, and FEA displacement/stress views):

```bash
python3 -m http.server 8765 --bind 127.0.0.1
```

- **Catalog & assemblies:** `http://127.0.0.1:8765/viewer/`
- **FEA results:** `http://127.0.0.1:8765/viewer/fea.html`

> Note: the web viewer UI text is currently in Brazilian Portuguese (`pt-BR`).

### Re-running FEA (`fea/`)

`fea/run.py` builds structural box geometry in FreeCAD, meshes it with Gmsh (`C3D10` tetrahedra), solves with CalculiX, and writes results to `fea/results/` (`fea/work/` scratch meshes are gitignored):

```bash
flatpak install --user flathub org.freecad.FreeCAD
source fea/env.sh && python3 fea/run.py
```

---

## Verification & Testing

Run the automated OpenSCAD assembly interference and smoke test suite (auto-detects native `openscad`, `OPENSCAD`, or Flatpak `org.openscad.OpenSCAD`):

```bash
./tests/run_tests.sh
```

Tests verify that:
- `tests/fit_test.scad`, `tests/fit_ring.scad`, and `tests/fit_ergonomics.scad` produce empty intersections (`Current top level object is empty`)
- Negative controls (`shift_upper=0.6`, `shift_plate=0.5`) properly detect collisions
- Representative `part.scad` variants render cleanly

---

## Documentation & Repo Layout

```text
tessera/
├── tessera.scad            # Core parametric library (box, ring, tray, connector)
├── part.scad               # Customizer / CLI entry point
├── preview.scad            # Assembled reference scene
├── export.sh               # Batch & single-part STL exporter
├── extras/
│   └── ergonomics.scad     # Optional front scoop, label pocket, size stamp
├── stl/                    # 63 watertight starter-bundle STLs (connector, ring, tray, z50, z100)
├── tests/
│   ├── run_tests.sh        # Automated OpenSCAD test runner
│   ├── calibration_kit.scad
│   ├── fit_test.scad
│   ├── fit_ring.scad
│   └── fit_ergonomics.scad
├── fea/                    # FreeCAD + Gmsh + CalculiX scripts & results/
├── viewer/                 # Three.js STL & FEA viewers (pt-BR UI)
└── docs/
    ├── PRINT_GUIDE.md      # PETG slicer settings & 220x220 bed plates
    ├── DESIGN_AUDIT.md     # CAD, clearance, overhang & manifold audit
    └── img/                # Studio preview renders
```

---

## Quality Fixes Applied (v2 — Backward Compatible)

All critical PETG printability items from [`docs/DESIGN_AUDIT.md`](docs/DESIGN_AUDIT.md) are implemented in [`tessera.scad`](tessera.scad) and re-exported in [`stl/connector/`](stl/connector/):

- **Stack connector 45° conical roof:** `stack = true` replaces the unsupported `Ø3.4 mm` flat blind bridge above `PEG_H` with a self-supporting 45° cone ceiling.
- **First-layer elephant-foot relief on connectors:** `EF_CHAMFER = 0.25 mm` bottom perimeter and `HOLE_D` entry chamfer prevent PETG first-layer flare from binding.
- **Drawer spacer fin clearance & guard:** `FIN_CLR = 0.15 mm` gap to the box outer face stops rubbing, plus an aspect-ratio `assert` (`fin_h <= max(20, fin_t * 12)`).
- **Parametric safety guards:** `assert` checks protect `RING_FW` boss clearance and prevent `dividers()` from crowding small footprints.

All 28 AABB-overlapping pairs of the `tower` multi-piece combination (`tests/combos.scad`) returned empty intersections (zero collisions), and `./tests/run_tests.sh` passes all 13/13 existing & ergonomic checks.

---

## License

Original geometry and source files are licensed under **CC BY-SA 4.0** (as noted in `tessera.scad`).
