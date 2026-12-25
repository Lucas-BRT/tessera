# Tessera CAD Geometry, Tolerance & Printability Audit

**Scope:** `tessera.scad`, `part.scad`, `preview.scad`, `export.sh`, `tests/fit_test.scad`, `tests/fit_ring.scad`  
**Process assumptions:** PETG, 0.4 mm nozzle, 0.2 mm layer height, 220 × 220 × 220 mm build volume, no supports.  
**Verification tools:** Exact analytic geometry (Python 3) + OpenSCAD CLI via Flatpak (`org.openscad.OpenSCAD`).

---

## Executive Summary

Overall, Tessera's core parametric architecture is sound: both assembly interference checks (`tests/fit_test.scad` and `tests/fit_ring.scad`) render empty, and the nominal mating geometry works without supports. However, the audit identified **one active code bug**, **one real PETG printability defect**, and several **tolerance, structural, and parameter-bound risks** worth addressing.

| # | Area | Severity | Verdict | Key Quantitative Result |
|---|------|----------|---------|-------------------------|
| 1 | `ring()` corner boss overhang | Low (latent fragility) | **Safe today, fragile if tuned** | 1D inward reach exceeds `RING_FW` by `0.45 mm`, but 2D boss corner arc clears rounded flange opening by **`1.890 mm`** — zero mid-air lip. |
| 2 | Stack connector blind hole ceiling | **High** | **Real PETG sag risk** | Unsupported **`Ø3.4 mm`** circular horizontal bridge with only **`0.10 mm`** clearance above peg tip (`PEG_H = 1.4` vs `PLATE_T = 1.5`). |
| 3 | `top_boss(H)` overhang & `nz = 2` | Low | **Safe** | Axial/diagonal overhang **`43.67°`** (`46.33°` max exposed at inner wall junction); **`9.60 mm`** vertical clearance above `bottom_boss()` on `nz = 2`. |
| 4 | Connector fins (drawer spacers) | **Medium** | **Zero clearance + bending stress** | Fin face sits at exact **`0.000 mm`** clearance from box wall; sharp 90° junction loads weak Z-interlayer adhesion (up to **100:1** aspect ratio at `fin_t = 1, fin_h = 100`). |
| 5 | Thin walls & parameter bounds | Low–Medium | **Mostly safe, loose UI bounds** | `4×4` tray diagonal web is **`8.65 mm`**; `2×2×2` floor bosses leave **`5.10 mm`** flat center span; `div_x = 10` on `nx = 2` swallows outer dividers inside walls; `outer(22) = 219.6 mm` leaves **`0.2 mm`** bed margin/side. |
| 6 | `preview.scad` line 4 bug | **High (bug)** | **Broken call signature** | Positional arg `["-y"]` binds to `stack`, `3` binds to `fins` (OpenSCAD warning on `tessera.scad:228`); spacer fin disappears and cones turn on. |

---

## Derived Constants Baseline (`tessera.scad`)

| Symbol | Formula | Value (mm) | Notes |
|--------|---------|------------|-------|
| `G` | `GAP / 2` | `0.200` | Junction origin to box outer face |
| `R_IN` | `R_OUT - WALL` | `1.900` | `FILLET = 1.500 <= R_IN` (valid) |
| `PLATE_T` | `CT - 0.1` | `1.500` | 7.5 layers @ 0.2 mm |
| `PEG_H` | `CT - 0.2` | `1.400` | 0.2 mm below box rim |
| `HOLE_D` | `PEG_D + 2*CLR_HOLE` | `3.400` | 0.20 mm radial clearance to peg |
| `LOBE_R` | `HOLE_D/2 + 1.1` | `2.800` | `1.100 mm` wall around hole |
| `P` | `G + PC` | `3.700` | Hole center offset from junction |
| `R_b` | `LOBE_R + CLR_FIT + BOSS` | `4.200` | `boss_2d()` corner arc radius |
| `SEAT_R` | `CONE_R - 0.1 + SEAT_CLR` | `2.550` | Bottom seat opening radius at `z = 0` |
| `RING_FW` | `PC + SEAT_R + BOSS` | `7.250` | Flange inner straight edge from outer face |

---

## Detailed Findings

### 1. Ring Corner Boss Overhang (`tessera.scad:50, 79, 175–177`)

**Result: Verified NO mid-air overhang with current constants, despite a `0.45 mm` 1D mismatch.**

- A 1D comparison of `boss_2d()` inward reach vs `RING_FW` suggests a lip:
  - `boss_2d()` max X/Y reach: `PC + LOBE_R + CLR_FIT + BOSS = 3.5 + 2.8 + 0.2 + 1.2 = 7.700 mm`
  - `RING_FW`: `PC + SEAT_R + BOSS = 3.5 + 2.55 + 1.2 = 7.250 mm`
  - Apparent 1D difference: `(LOBE_R + CLR_FIT) - SEAT_R = 3.000 - 2.550 = +0.450 mm`
- In actual **2D geometry**, the flange opening is not a sharp corner at `(7.25, 7.25)`—it is `translate([RING_FW, RING_FW]) rrect(L - 2*RING_FW, W - 2*RING_FW, R_IN)` (`tessera.scad:175`).
  - `boss_2d()`'s inward corner arc is centered at `(PC, PC) = (3.5, 3.5)` with radius `R_b = 4.200 mm`.
  - The flange opening's corner arc is centered at `(RING_FW + R_IN, RING_FW + R_IN) = (9.15, 9.15)` with radius `R_IN = 1.900 mm`.
  - Center-to-center distance: $\sqrt{2}\,(9.15 - 3.5) = 7.9903\text{ mm}$.
  - Sum of radii: $4.200 + 1.900 = 6.1000\text{ mm}$.
  - **Minimum 2D support margin:** $7.9903 - 6.1000 = \mathbf{1.8903\text{ mm}}$.
  - The straight edge of `boss_2d()` at `x = 7.700 mm` ends at `y = PC = 3.500 mm`, well before the flange opening begins at `y = 7.250 mm`.
- **Verification:**
  - Dense 0.01 mm grid sampling across `[0, 10] × [0, 10] mm`: **0 overhang points**.
  - OpenSCAD 2D intersection of `at_corners(L, W) boss_2d()` and the `ring(4, 4)` flange opening: **empty** (no overlap).
- **Latent risk:** `RING_FW` is derived from `SEAT_R` (`2.55`) rather than `max(SEAT_R, LOBE_R + CLR_FIT)` (`3.00`). If future tuning grows `LOBE_R` or shrinks `R_IN` / `SEAT_R`, a real 90° mid-air lip could appear.

---

### 2. Stack Connector Blind Hole Ceiling (`tessera.scad:229–233`)

**Result: Confirmed PETG bridging/sag risk with minimal vertical clearance.**

- In `connector(q, stack = true)`:
  - Cone starts at `z = t - EPS = 1.49 mm`, base radius `CONE_R = 2.4 mm`, top radius `CONE_R - CONE_H = 0.6 mm` (flat top `Ø1.2 mm`), height `CONE_H = 1.8 mm` (cone top `z = 3.30 mm`).
  - Hole subtraction: `translate([c[0], c[1], -1]) cylinder(d = HOLE_D, h = t + 1, $fn = 28)` (`tessera.scad:233`).
  - The hole terminates abruptly as a **flat horizontal blind ceiling** at `z = PLATE_T = 1.500 mm` with an unsupported circular bridge diameter of **`HOLE_D = 3.400 mm`**.
- **Critical clearance budget:**
  - Peg protrudes `PEG_H = 1.400 mm` from pocket floor (`z_box = H - CT`).
  - Connector sits on pocket floor (`z_box = H - CT` to `H - 0.1`).
  - **Nominal vertical gap above peg tip to blind hole ceiling:** `PLATE_T - PEG_H = 1.500 - 1.400 = 0.100 mm`.
- **PETG risk:**
  - Lower part-cooling fans recommended for PETG peg strength (`30–50%` in `README.md`) increase bridge droop.
  - A circular bridge of `Ø3.4 mm` with **0.10 mm** headroom can easily sag `0.1–0.25 mm` and bottom out on the peg tip, lifting the connector proud of the box rim and preventing stacked boxes from seating flush.
- **Geometry constraint on a conical roof:**
  - A full 45° conical cavity starting at `z = 1.50 mm` (`r1 = 1.70 mm`, `r2 = 0`, `h = 1.70 mm`) peaks at `z = 3.20 mm` — leaving only **`0.10 mm`** above the apex to the cone top (`z = 3.30 mm`).
  - Horizontal wall between cavity edge (`r = 1.70`) and cone base (`r = 2.40`) is `0.70 mm` → perpendicular wall thickness between two parallel 45° cones is $0.70 / \sqrt{2} = \mathbf{0.495\text{ mm}}$ (~1.24 extrusion widths @ 0.4 mm).
- **Recommended fix (see Tier 2):**
  - Replace the flat blind ceiling with a **truncated 45° conical taper** inside the cone terminating in a small **`Ø0.8–1.0 mm` vertical vent hole** (or capped at `d = 1.0 mm`, `z = 2.70 mm`, leaving `0.60 mm` = 3 layers ceiling). A `Ø0.8 mm` through-vent eliminates bridging *and* air trapping while preserving a `0.20 mm` bevel ring on the cone flat (`Ø1.2 mm`).

---

### 3. `top_boss(H)` Overhang & `nz = 2` Clearance (`tessera.scad:82–87, 91`)

**Result: Printable without supports; generous clearance on minimum box height.**

- `top_boss(H)` hulls the extruded `boss_2d()` (`z = H - 2.8 .. H`) down to a point at `[PC, PC, H - CT - BOSS - taper_dz]`, where:
  $$\text{taper\_dz} = P + \text{LOBE\_R} + \text{CLR\_FIT} + \text{BOSS} - \text{PC} = G + R_b = 0.2 + 4.2 = 4.400\text{ mm}$$
  (Because `P = G + PC`, the formula accidentally adds `G = 0.2 mm` of extra taper height, making the angle slightly steeper/safer than 45°.)
- **Overhang angles from vertical:**
  - Axial (`+x` / `+y`) and `+45°` diagonal inward (circular arc radius `R_b = 4.2 mm` centered at `[PC, PC]`):
    $$\theta = \arctan\!\left(\frac{4.2}{4.4}\right) = \mathbf{43.67^\circ}$$
  - Corner intersection with the **exposed inner wall** (`x = WALL = 1.6, y = PC + R_b = 7.7`):
    $$\theta_{\text{inner}} = \arctan\!\left(\frac{\sqrt{(1.6-3.5)^2 + 4.2^2}}{4.4}\right) = \arctan\!\left(\frac{4.610}{4.4}\right) = \mathbf{46.33^\circ}$$
  - Corner intersection with the outer wall (`x = 0, y = 7.7`): `51.17°` (encased inside solid `1.6 mm` exterior wall, not an exposed overhang).
- **Minimum `nz = 2` (`H = 20.0 mm`) clearances:**
  - `top_boss(20)` extruded section: `z = 17.20 .. 20.00 mm`
  - `top_boss(20)` apex: `z = 20.0 - 1.6 - 1.2 - 4.4 = 12.800 mm`
  - `bottom_boss()` top: `z = SEAT_H + BOSS = 3.200 mm` (radius `3.750 mm`)
  - `FLOOR + FILLET` top: `z = 3.100 mm`
  - **Vertical gap (`top_boss` apex → `bottom_boss` top):** **`9.600 mm`**
  - OpenSCAD verification: `intersection() { top_boss(20); bottom_boss(); }` → **`Current top level object is empty.`** (`0.096 s`).

---

### 4. Connector Fins — Drawer Spacers (`tessera.scad:221–230`, `part.scad:41–44`)

- **Zero nominal clearance to box outer face:**
  - Box faces sit at `±G` (`±0.200 mm`) from the junction origin.
  - `-y` fin spans `y ∈ [G - fin_t, G]` → inner face at `y = +G` (**`0.000 mm`** clearance).
  - `+y` fin spans `y ∈ [-G, -G + fin_t]` → inner face at `y = -G` (**`0.000 mm`** clearance).
  - Same for `-x` and `+x`.
  - Real-world effect: `tests/fit_test.scad` passes because coplanar touching faces produce an empty CSG intersection, but PETG seam zits or warping will create light interference/friction against the box wall.
- **Structural stress at 90° plate-to-fin junction:**
  - Fin is printed **upside down** (`translate([0, 0, PLATE_T]) rotate([180, 0, 0])`), so layer lines lie perpendicular to the fin height `fin_h`.
  - At the sharp 90° inner corner (`z_local = 0`, `y = ±G`), there is no fillet/chamfer to distribute bending stress.
  - Worst-case Customizer bounds (`fin_t = 1 mm`, `fin_h = 100 mm`): **100:1** aspect ratio (`2.5` perimeters @ 0.4 mm). Even at `export.sh`'s thinnest preset (`fin_t = 2 mm`, `fin_h = 20 mm`), the aspect ratio is **10:1** and lateral pressure from drawer contents loads weak PETG Z-interlayer adhesion.
- **Why `part.scad` disables `stack` when `fins != []`:**
  - Line 43: `else translate([0, 0, PLATE_T]) rotate([180, 0, 0]) connector(q, false, fins, fin_t, fin_h);`
  - Because fin connectors print upside down, enabling `stack = true` would place the `1.8 mm` tall cones **pointing down onto the build plate**, elevating the entire flat plate into mid-air (unprintable without supports).
- **First-layer elephant foot impact:**
  - **Flat connectors (`fins == []`):** plate bottom (`z = 0`) is layer 1 → elephant foot flares the bottom plate perimeter and narrows the **peg entry opening** of `HOLE_D = 3.4 mm`.
  - **Fin connectors (`fins != []`):** plate **top** (`z_local = PLATE_T`) is layer 1 → elephant foot flares the top perimeter (tightening pocket drop-in) and narrows the hole rim at `z_local = PLATE_T`.

---

### 5. Thin Walls, Edge Cases & Parameter Bounds

- **`4×4` tray (`L = W = 36.0 mm`) with `Ø20 mm` `finger_hole` + corner cutouts:**
  - `o = WALL + CLR_FIT = 1.800 mm`.
  - Corner cutout arc center in tray frame: `(PC - o, PC - o) = (1.700, 1.700)`, radius `R_b + CLR_FIT = 4.400 mm`.
  - Center-to-corner-arc-center distance: $\sqrt{2}\,(18.0 - 1.7) = 23.052\text{ mm}$.
  - **Minimum diagonal web (finger hole to corner cutout):** $23.052 - 10.0 - 4.4 = \mathbf{8.652\text{ mm}}$ (strong).
  - *Note:* The shortest web on a `4×4` tray is actually the **straight-edge** web from the finger hole to the tray rim: $18.0 - 10.0 = \mathbf{8.000\text{ mm}}$ (still strong).
  - Span between adjacent corner cutouts along one edge: $36.0 - 2(1.7 + 4.4) = \mathbf{23.800\text{ mm}}$.
- **`2×2×2` box interior usable cavity (`19.6 × 19.6 × 20.0 mm`):**
  - Wall-to-wall interior span: `16.4 × 16.4 mm`.
  - Clear interior height: `18.4 mm` to rim (`16.8 mm` under pockets/plates).
  - Each `bottom_boss()` stands **`SEAT_H + BOSS = 3.200 mm`** tall — protruding **`1.600 mm`** above `FLOOR = 1.600 mm` — and extends `PC + SEAT_R + BOSS = 7.250 mm` from each outer face.
  - Flat unobstructed floor span between opposite corner bosses: $19.6 - 2(7.25) = \mathbf{5.100\text{ mm}}$ (31% of interior width).
- **`div_x = 10` on `nx = 2` (`L = 19.6 mm`, `t = 1.2 mm`):**
  - Center-to-center spacing: `19.6 / 11 = 1.782 mm` → clear slot gap **`0.582 mm`**.
  - Outermost dividers (`i = 1` and `i = 10`) span `[1.182, 2.382] mm`, overlapping the `1.6 mm` outer wall and swallowing ~35% of their thickness into it.
  - Dividers intersect `bottom_boss()` and `top_boss()` inside the corner zones, but because `box()` subtracts `bottom_seat()` and `top_pocket()` **after** unioning dividers (`tessera.scad:127–132`), geometry remains valid and manifold (no corrupted seats/pockets), just unusable sliver compartments.
- **`rib_h = 8` on `nz = 2` (`H = 20.0 mm`):**
  - Rib top sits at `FLOOR + 8 = 9.600 mm`, leaving `8.800 mm` below the pocket floor (`z = 18.4`).
  - With default `rib_s = 50`, `round(19.6/50) - 1 = -1` → **silently generates 0 ribs**. Even at minimum Customizer `rib_s = 20`, `round(19.6/20) - 1 = 0` → still 0 ribs (first rib appears at `nx = 4`, `L = 39.6 mm` for `rib_s = 20`, or `nx = 8`, `L = 79.6 mm` for `rib_s = 50`).
- **`22×22` bed boundary & elephant foot vs `GAP`:**
  - `outer(22) = 219.600 mm` → **`0.200 mm`** margin per side on a 220 mm bed (zero room for skirt/brim).
  - `GAP / 2 = 0.200 mm` per side. Typical uncompensated PETG elephant foot (`0.15–0.35 mm` per side) can bridge adjacent box bottoms at layer 1 unless slicer elephant-foot compensation (`0.2–0.3 mm`) is enabled.
- **Connector wall thickness (`LOBE_R - HOLE_D/2 = 1.100 mm`):**
  - `1.100 / 0.4 = 2.75` extrusion widths → does not fit 4 clean 0.4 mm perimeters (needs `1.6 mm`).
  - Classic perimeter generators produce 2 walls (`0.8 mm`) + a narrow `0.3 mm` gap-fill seam; **Arachne** (variable-width wall generator in PrusaSlicer/OrcaSlicer) handles `1.1 mm` smoothly without weak gap-fill voids.

---

### 6. Code Bugs & Inconsistencies

1. **`preview.scad` line 4 — positional argument bug (CONFIRMED via OpenSCAD CLI):**
   ```openscad
   // Current (broken):
   translate([30-GAP/2, -GAP/2, 30-CT]) connector(Q2, ["-y"], 3, 20);
   ```
   `connector` signature (`tessera.scad:215`):
   ```openscad
   module connector(q = Q4, stack = false, fins = [], fin_t = 3, fin_h = 20)
   ```
   Passing positional args binds `stack = ["-y"]` (truthy list → enables cones!), `fins = 3` (number instead of list!), `fin_t = 20`, `fin_h = 20`.  
   Verbatim OpenSCAD output:
   ```text
   WARNING: len() parameter could not be converted in file tessera.scad, line 228
   WARNING: undefined operation (undefined > number) in file tessera.scad, line 228
   ```
   Result: the fin is omitted and stack cones are erroneously rendered.

2. **`part.scad` Customizer bounds & UX edge cases:**
   - Allows `nx = 2..22, ny = 2..22` for `ring` and `tray`, which fail `assert(nx >= 4 && ny >= 4)` at render time.
   - Silently overrides `stack = true` to `false` when `fin_side != "none"` (correct for printability, should be noted in the Customizer comment).
   - `fin_side = "-x-y"` silently clamps `corners` to `1` (`ok = [[1, 1]]`).
   - `div_x` / `div_y` allow up to `10` on `nx = 2` without clamping or warning.

3. **`export.sh` minor inconsistency:**
   - Passes `nz = 1` for `ring`, `tray`, and `connector` (e.g., `one ring $a $b 1`). Harmless because those modules ignore `nz`, though visually misleading.
   - Exports `fin_t = 2, 5, 8` while `part.scad` defaults to `fin_t = 3` (fine, just undocumented).

---

## OpenSCAD Verification Log

All checks executed via `flatpak run --filesystem="$PROJECT" --filesystem=/tmp org.openscad.OpenSCAD` (temp outputs removed):

| Check | Result | Time |
|-------|--------|------|
| `tests/fit_test.scad` | `Current top level object is empty.` | `0:00:35.753` |
| `tests/fit_ring.scad` | `Current top level object is empty.` | `0:00:40.619` |
| `preview.scad` | `WARNING: len() parameter could not be converted in file tessera.scad, line 228` + `undefined operation (undefined > number)` | — |
| `ring(4,4)` 2D boss vs flange opening | Empty (`Current top level object is not a 2D object.` on empty SVG export) | `0:00:00.000` |
| `box(2,2,2)` `top_boss(20)` vs `bottom_boss()` | `Current top level object is empty.` | `0:00:00.096` |

---

## Prioritized Recommendations

### Tier 1 — Safe, Non-Breaking Patches (Apply Immediately, Zero Compatibility Impact)

1. **Fix `preview.scad` line 4** (named arguments):
   ```openscad
   translate([30-GAP/2, -GAP/2, 30-CT]) connector(Q2, fins = ["-y"], fin_t = 3, fin_h = 20);
   ```
2. **Document `part.scad` Customizer constraints** in comments (`stack` ignored with fins; `ring`/`tray` need `>= 4`; `fin_side="-x-y"` forces 1 corner; recommend Arachne slicing for `1.1 mm` connector lobes and `0.2–0.3 mm` elephant-foot compensation).
3. **Couple `RING_FW` defensively (comment or `max`)** in `tessera.scad`:
   ```openscad
   RING_FW = PC + max(SEAT_R, LOBE_R + CLR_FIT) + BOSS; // wait: changes 7.25 -> 7.70 (see Tier 2)
   ```
   *(Keep current `RING_FW` for Tier 1; only add an `assert` verifying `boss_2d()` clears the rounded flange opening if parameters change.)*
4. **Update `README.md` PETG notes:** mention enabling **Arachne** perimeter generator (for the `1.10 mm` connector wall) and **0.2 mm elephant-foot compensation** (for `GAP = 0.4 mm` and flat/upside-down connectors).

### Tier 2 — High-Value Geometry & Printability Improvements (Approve Before Changing `tessera.scad`)

1. **Eliminate flat blind ceiling on stack connectors** (`tessera.scad:233`):
   Replace the flat `Ø3.4 mm` bridge with a 45° chamfered cavity tapering to a `Ø0.8 mm` through-vent (fully compatible with existing boxes, pegs, and seats):
   ```openscad
   for (c = cs) {
       translate([c[0], c[1], -1]) cylinder(d = HOLE_D, h = stack ? t + 1 : t + 2, $fn = 28);
       if (stack) {
           // 45° conical roof above hole + 0.8 mm vent (no flat bridge, no air trap)
           translate([c[0], c[1], t - EPS])
               cylinder(r1 = HOLE_D/2, r2 = 0.4, h = HOLE_D/2 - 0.4 + EPS, $fn = 28);
           translate([c[0], c[1], t + HOLE_D/2 - 0.4 - EPS])
               cylinder(d = 0.8, h = 2, $fn = 20);
       }
   }
   ```
   *Compatibility:* **100% backward compatible** with all printed boxes, rings, and trays.  
   *Note:* Check cone top ring width: cone top flat is `Ø1.2 mm`, vent is `Ø0.8 mm` → leaves `0.20 mm` rim (or cap cavity at `z = t + 1.2 = 2.7 mm` with `r2 = 0.5 mm`, no through-hole, leaving 3 solid layers = `0.6 mm` above a tiny `Ø1.0 mm` bridge).

2. **Add `0.15 mm` wall clearance & chamfer/gusset on connector fins** (`tessera.scad:221–228`):
   - Shift fin inner face outward by `0.15 mm` (`fin_clr = 0.15`) so fins do not rub/bow against box walls (`fy0 = G + fin_clr - fin_t` for `-y`, etc.), or adjust nominal `fin_t` accordingly.
   - Add a `45°` `1.0 mm` gusset/chamfer strip along the 90° junction between plate bottom (`z = 0`) and fin inner face (only where it does not intersect the box rim—note: exterior side has full room for a gusset!).
   - *Compatibility:* Minor change to spacer gap sizing only; boxes/rings/trays unaffected.

3. **Add `0.2–0.3 mm` first-layer chamfer on connectors** (anti-elephant-foot):
   - Slight chamfer on `HOLE_D` bottom entry (flat connectors) and outer plate edge (both flat and upside-down fin connectors) prevents PETG elephant foot from binding during assembly without altering slicer settings.
   - *Compatibility:* **100% backward compatible.**

4. **Guard `dividers()` against outer-wall overlap & narrow slots** (`tessera.scad:148`):
   - Assert or clamp minimum slot spacing (e.g. `L / (div_x + 1) >= WALL + 2`), or document recommended max `div_x <= floor(nx / 1.5)` so users do not print unusable `0.58 mm` slits on `nx = 2`.
   - *Compatibility:* Only affects extreme Customizer combinations.

5. **Guard `RING_FW` parametrically**:
   - Use `assert(sqrt(2)*(RING_FW + R_IN - PC) > (LOBE_R + CLR_FIT + BOSS + R_IN), "ring boss overhangs flange");` — guarantees any future edit to `R_IN`, `LOBE_R`, `BOSS`, or `SEAT_R` fails loudly instead of silently introducing a 90° mid-air lip.
   - *Compatibility:* **100% backward compatible.**
