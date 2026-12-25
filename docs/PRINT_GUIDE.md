# Tessera — PETG Print & 220×220 mm Bed-Packing Guide

Shop-ready slicing, orientation, bed-packing, and fit-tuning reference for Tessera's exact geometry (`U = 10 mm`, `GAP = 0.4 mm`, `outer(n) = 10n − 0.4 mm`, **0.4 mm nozzle**, **220×220×220 mm** bed, **PETG**).

## 1. Key Geometry Constraints

| Feature | Constant | Value | Slicer implication |
|---------|----------|-------|--------------------|
| Wall / floor thickness | `WALL`, `FLOOR` | 1.6 mm | Exact multiple of 4 × 0.4 mm perimeters / 8 × 0.2 mm layers → solid walls, no gap fill |
| Floor ribs & dividers | `rib_t`, `div t` | 1.2 mm | 3 × 0.4 mm lines; **Arachne** avoids thin-wall gaps and under-extrusion |
| Connector lobe wall | `LOBE_R − HOLE_D/2` | 1.1 mm | 2.75 × nozzle width → Arachne recommended for clean concentric rings around Ø3.4 mm holes |
| Peg / hole clearance | `CLR_HOLE` | 0.20 mm radial | `PEG_D = 3.0 mm`, `HOLE_D = 3.4 mm`; keep ≥ 0.15 mm for PETG |
| Plate / pocket & tray / ring | `CLR_FIT` | 0.20 mm / side | `PLATE_T = 1.5 mm` in `CT = 1.6 mm` pocket (0.1 mm recessed below rim) |
| Stack cone / seat clearance | `SEAT_CLR` | 0.25 mm horiz. | 45° cone (`CONE_R = 2.4 mm`, `CONE_H = 1.8 mm`) & 45° seat (`SEAT_R = 2.55 mm`, `SEAT_H = 2.0 mm`) |
| Corner bosses & seats | `BOSS` | 1.2 mm | 45° self-supporting taper underneath top bosses; 0.4 mm elephant-foot relief at bottom seat |
| Ring flange | `RING_FL`, `RING_FW` | 5.0 / 7.25 mm | Print open side up; no supports needed |
| Tray panel | `TRAY_T` | 2.0 mm | 10 × 0.20 mm layers; outer size = `10n − 4.0 mm` |
| Inter-part grid gap | `GAP` | 0.4 mm | `outer(n) = 10n − 0.4 mm` (`n = 2..22`) |

## 2. Print Orientation Table

Print every part **as exported by `part.scad` / `export.sh`** — zero supports required across the entire system.

| Part | Orientation on bed | Supports | Notes |
|------|--------------------|----------|-------|
| `box` | Floor down, open top up | None | 45° corner boss tapers and 45° bottom seats self-support. |
| `box_open` | Floor down, plain rim up | None | Same body, no top pockets/pegs. |
| `ring` | Bottom (flange side) down, pockets/pegs up | None | Keep elephant-foot compensation active so seats stay crisp. |
| `tray` | Flat, either face down | None | Textured PEI transfers cleanly to the visible face. |
| `connector` (flat) | Plate down, through-holes vertical | None | First layer sets pocket fit; add outer brim only if lifting. |
| `connector` (stack) | Plate down, cones pointing up | None | Keep 30–50% cooling so small Ø2.4→0.6 mm cones do not slump. |
| `connector` (fin spacer) | **Upside down** (plate on bed, fin vertical) | None | Already flipped in `part.scad`. Keep fin ≥ 2 mm thick for rigidity; enable a 3–5 mm brim on tall fins (`fin_h > 30 mm`). |

## 3. Recommended Slicer Settings (OrcaSlicer / PrusaSlicer / Bambu Studio)

- **Layer height:** `0.20 mm` (first layer `0.20 mm`). Exact divisor of `FLOOR` (1.6 mm), `CT` (1.6 mm), `TRAY_T` (2.0 mm), `RING_FL` (5.0 mm), and `RING_H` (10.0 mm).
- **Perimeters / walls:** `4` (`1.6 mm` with 0.4 mm nozzle) → boxes and rings print with fully solid walls.
- **Wall generator:** **Arachne** — handles `1.2 mm` ribs/dividers and `1.1 mm` connector lobe walls cleanly without hollow seam gaps.
- **Infill:** `15% gyroid` (only affects the interior of corner bosses; everything else is solid perimeters/top/bottom).
- **Top / bottom shell layers:** `4–5` bottom (`0.8–1.0 mm`, or `8` bottom layers for `1.6 mm` solid floor on plain boxes) and `4–5` top.
- **Temperatures & bed:** Nozzle `235–245 °C`, bed `75–85 °C` (adjust per filament TDS). Use **textured PEI** or a thin glue-stick/release layer on **smooth PEI** — PETG can permanently bond to bare smooth PEI.
- **Cooling:** `30–50%` general fan for strong layer bonding on `PEG_D = 3.0 mm` pegs. Increase slightly (up to `60–70%`) on small layers/overhangs (connector stack cones and tall thin fins).
- **Seam position:** **Aligned / Rear** (away from the four rounded corner arcs, pegs, and pockets so seam zits never interfere with connector seating).
- **Elephant foot compensation:** `0.10–0.15 mm` — protects the bottom conical seat opening (`SEAT_R = 2.55 mm`) and connector plate bottom edge (`PLATE_T = 1.5 mm`).
- **Retraction & drying:** Dry PETG (`60–65 °C`, 4–6 h) before batch-printing connectors; wet PETG strings inside pockets and peg holes.

## 4. 220×220 mm Bed Limits & Starter-Bundle Packing Recipes

- **Hard limit (`22u`):** `outer(22) = 219.6 mm` — **no skirt or brim possible**; disable purge/prime lines that intrude into the print area.
- **Safe limit (`21u`):** `outer(21) = 209.6 mm` — leaves ~5.2 mm margin per side for a skirt, small brim, and purge clearance.
- **Part spacing:** `4–5 mm` minimum between adjacent parts (use `5 mm` when possible).

Starter bundle footprints from `export.sh`: `5u = 49.6 mm`, `10u = 99.6 mm`, `15u = 149.6 mm`, `20u = 199.6 mm` (`tray` is `3.6 mm` smaller per axis).

| Plate | Contents (orientations flat on bed) | Packed envelope (5 mm gap unless noted) | Notes |
|-------|-------------------------------------|----------------------------------------|-------|
| A | 4 × `10×10` boxes (`99.6 × 99.6`) | `204.2 × 204.2 mm` | 2×2 grid; ~8 mm margin per side. |
| B | 6 × `5×10` boxes (`49.6 × 99.6`) | `158.8 × 204.2 mm` | 3×2 grid; room for a batch of connectors beside it. |
| C | 9 × `5×5` boxes (`49.6 × 49.6`) | `158.8 × 158.8 mm` | 3×3 grid (up to 12 in 4×3 with 4 mm gap: `210.4 × 156.8 mm`). |
| D | 1 × `15×15` + 1 × `5×15` + 3 × `5×5` | `204.2 × 203.2 mm` (4 mm Y gap) | Packs cleanly on one plate; use `rib_h=5` (`_n5`) on `15×15`. |
| E | 1 × `10×15` + 1 × `5×15` | `154.2 × 149.6 mm` | Add 2 × `5×5` along the free edge (`204.2 mm` total). |
| F | 2 × `10×20` (`99.6 × 199.6`) | `204.2 × 199.6 mm` | Side-by-side. |
| G | 1 × `15×20` + 1 × `5×20` | `204.2 × 199.6 mm` | Side-by-side. |
| H | 1 × `20×20` (`199.6 × 199.6`) | `199.6 × 199.6 mm` | **1 per plate**; ~10 mm margin per side for brim if warping. |
| I | Rings (same footprint rules as boxes) | ≤ `204.2 mm` | Print separately from trays; avoid nesting trays inside rings with brims. |
| J | Trays (`46.0 / 96.0 / 146.0 / 196.0 mm`) | ≤ `197.0 mm` | Pair `10×10` (2×2 = `197.0 mm`) or `15×15` + `5×15` (`197.0 × 146.0 mm`). |
| K | Connector batch (`4c` ≈ `13 × 13 mm`) | `175 × 175 mm` (10×10 grid) | Up to ~100 connectors/plate; group flat and stack separately if tuning cooling. |

> For `150–200 mm` wide footprints (`15×15`, `15×20`, `20×20`), use the ribbed `_n5` variants (`rib_h=5`, `rib_s=50`). FEA in `fea/` shows 5 mm ribs cut floor sag under 5 kg from 2.5 mm to 0.8 mm for only +3.7% material.

## 5. PETG Fit-Tuning & Troubleshooting

Before committing to a full starter bundle, run a quick fit check using `tests/calibration_kit.scad` (if present in your checkout; otherwise print one `2×2×2` box plus one flat and one stack `4c` connector as recommended in `README.md`).

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Pegs bind in connector holes | PETG ooze, slight over-extrusion, or tight hole tolerance | Calibrate flow/PA first; then raise `CLR_HOLE` in `tessera.scad` by `+0.05 mm` (e.g. `0.20 → 0.25`). |
| Connector plate binds inside pocket (or tray binds in ring) | Elephant foot on bottom layer or oversize perimeter width | Increase elephant-foot comp to `0.15 mm`; if still tight, raise `CLR_FIT` by `+0.05 mm` (`0.20 → 0.25`). |
| Stack cones bottom out / rock in seats | Seam blob on seat/cone, elephant foot on bottom corner, or tight cone clearance | Keep seam aligned away from corners, verify elephant-foot comp, or raise `SEAT_CLR` by `+0.05 mm` (`0.25 → 0.30`). |
| Stringing / blobs inside pockets & peg holes | Wet filament or excessive nozzle temp / low retraction | Dry PETG (`60–65 °C`, 4–6 h), drop nozzle `5 °C`, tune retraction and wipe-on-retract. |
| Corners warp on `150–200 mm` boxes | Drafts, cool bed, or high part-cooling fan | Disable fan for first 3–5 layers, keep bed at `80–85 °C`, shield from drafts/enclose printer, add a `5 mm` outer brim (fits safely up to `20u = 199.6 mm`). |
| Weak / snapping pegs | Too much cooling or under-extruded small perimeter | Lower general fan to `30%`, verify 4 perimeters + Arachne, check nozzle temp is not below `235 °C`. |
| Thin-wall gaps in `1.2 mm` ribs/dividers | Classic wall generator leaving tiny center gap | Switch wall generator to **Arachne**. |
