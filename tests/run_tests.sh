#!/usr/bin/env bash
# Automated geometry & regression test runner for Tessera.
# Auto-detects OPENSCAD env var, native `openscad`, or Flatpak org.openscad.OpenSCAD.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/tessera-tests.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

# Detect OpenSCAD command into an array.
if [ -n "${OPENSCAD:-}" ]; then
  read -r -a OSCAD <<< "$OPENSCAD"
elif command -v openscad >/dev/null 2>&1; then
  OSCAD=(openscad)
elif command -v flatpak >/dev/null 2>&1 && flatpak info org.openscad.OpenSCAD >/dev/null 2>&1; then
  OSCAD=(flatpak run "--filesystem=$REPO_DIR" "--filesystem=$TMP_DIR" org.openscad.OpenSCAD)
else
  echo "ERROR: OpenSCAD not found. Install openscad, Flatpak org.openscad.OpenSCAD, or set OPENSCAD=..." >&2
  exit 1
fi

PASS=0
FAIL=0

record_pass() {
  PASS=$((PASS + 1))
  printf "  [PASS] %s\n" "$1"
}

record_fail() {
  FAIL=$((FAIL + 1))
  printf "  [FAIL] %s\n" "$1"
  if [ -n "${2:-}" ]; then
    sed 's/^/         /' "$2"
  fi
}

run_scad() {
  local out_stl=$1 log=$2 scad_file=$3
  shift 3
  rm -f "$out_stl"
  "${OSCAD[@]}" -o "$out_stl" "$@" "$scad_file" >"$log" 2>&1
}

assert_empty() {
  local name=$1 scad_file=$2
  shift 2
  local out="$TMP_DIR/${name}.stl" log="$TMP_DIR/${name}.log"
  if run_scad "$out" "$log" "$scad_file" "$@"; then
    if grep -q "Current top level object is empty" "$log" && [ ! -s "$out" ]; then
      record_pass "$name (empty top-level object)"
    else
      record_fail "$name (expected empty top-level object, got mesh or missing message)" "$log"
    fi
  else
    # Some OpenSCAD versions exit non-zero on empty top-level object.
    if grep -q "Current top level object is empty" "$log" && [ ! -s "$out" ]; then
      record_pass "$name (empty top-level object)"
    else
      record_fail "$name (OpenSCAD error)" "$log"
    fi
  fi
}

assert_mesh() {
  local name=$1 scad_file=$2
  shift 2
  local out="$TMP_DIR/${name}.stl" log="$TMP_DIR/${name}.log"
  if run_scad "$out" "$log" "$scad_file" "$@"; then
    if grep -q "Current top level object is empty" "$log"; then
      record_fail "$name (unexpectedly empty)" "$log"
    elif grep -q "^ERROR:" "$log"; then
      record_fail "$name (ERROR in OpenSCAD output)" "$log"
    elif [ ! -s "$out" ]; then
      record_fail "$name (missing or empty STL: $out)" "$log"
    else
      local bytes
      bytes=$(wc -c < "$out")
      record_pass "$name (${bytes} bytes)"
    fi
  else
    record_fail "$name (OpenSCAD exited non-zero)" "$log"
  fi
}

echo "Using OpenSCAD: ${OSCAD[*]}"
echo "Repo: $REPO_DIR"
echo ""

echo "1) Fit interference tests (must render EMPTY):"
found_fit=0
for f in "$SCRIPT_DIR"/fit_*.scad; do
  [ -e "$f" ] || continue
  found_fit=1
  base="$(basename "$f" .scad)"
  assert_empty "$base" "$f"
done
if [ "$found_fit" -eq 0 ]; then
  record_fail "no tests/fit_*.scad files found"
fi

echo ""
echo "2) Negative controls (must produce NON-empty mesh):"
assert_mesh "fit_test_shift_upper_0.6" "$SCRIPT_DIR/fit_test.scad" -D shift_upper=0.6
assert_mesh "fit_test_shift_plate_0.5" "$SCRIPT_DIR/fit_test.scad" -D shift_plate=0.5

echo ""
echo "3) part.scad smoke renders (must produce NON-empty mesh without ERROR):"
PART="$REPO_DIR/part.scad"
assert_mesh "part_box_2x2x2"            "$PART" -D 'part="box"' -D nx=2 -D ny=2 -D nz=2
assert_mesh "part_box_5x5x5_div_ribs"   "$PART" -D 'part="box"' -D nx=5 -D ny=5 -D nz=5 -D div_x=1 -D div_y=1 -D rib_h=5
assert_mesh "part_box_open_3x3x3"       "$PART" -D 'part="box_open"' -D nx=3 -D ny=3 -D nz=3
assert_mesh "part_ring_4x4"             "$PART" -D 'part="ring"' -D nx=4 -D ny=4 -D nz=1
assert_mesh "part_tray_4x4"             "$PART" -D 'part="tray"' -D nx=4 -D ny=4 -D nz=1
assert_mesh "part_connector_4c_flat"    "$PART" -D 'part="connector"' -D corners=4 -D stack=false
assert_mesh "part_connector_4c_stack"   "$PART" -D 'part="connector"' -D corners=4 -D stack=true
assert_mesh "part_connector_2c_fin_my"  "$PART" -D 'part="connector"' -D corners=2 -D 'fin_side="-y"' -D fin_t=5 -D fin_h=20

echo ""
echo "Summary: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
