#!/usr/bin/env bash
# Export the starter bundle (50 mm steps, fits a 220 mm bed) to stl/<height>/.
# Usage: ./export.sh            -> full bundle
#        ./export.sh box 3 7 4  -> one part (part nx ny nz)
set -euo pipefail
cd "$(dirname "$0")"
OPENSCAD=${OPENSCAD:-openscad}

one() { # part nx ny nz [extra -D args...]
  local part=$1 nx=$2 ny=$3 nz=$4; shift 4
  local dir="stl/${part}" name="${part}_${nx}x${ny}"
  case $part in box|box_open) dir="stl/z$((nz*10))"; name="${part}_${nx}x${ny}x${nz}";; esac
  name=${NAME:-$name}
  mkdir -p "$dir"
  $OPENSCAD -q -o "$dir/$name.stl" \
    -D "part=\"$part\"" -D nx=$nx -D ny=$ny -D nz=$nz "$@" part.scad
  echo "$dir/$name.stl"
}

if [ $# -ge 4 ]; then one "$@"; exit; fi

for a in 5 10 15 20; do for b in 5 10 15 20; do
  [ "$b" -lt "$a" ] && continue          # 5x10 == 10x5 rotated
  for z in 5 10; do one box $a $b $z; done
  # from 150 mm, a ribbed variant (5 mm ribs every 50 mm)
  if [ "$b" -ge 15 ]; then for z in 5 10; do NAME="box_${a}x${b}x${z}_n5" one box $a $b $z -D rib_h=5; done; fi
  one ring $a $b 1
  one tray $a $b 1
done; done
for c in 1 2 4; do
  NAME="connector_${c}c" one connector 2 2 1 -D corners=$c
  NAME="connector_${c}c_stack" one connector 2 2 1 -D corners=$c -D stack=true
done
for t in 2 5 8; do NAME="connector_2c_fin${t}" one connector 2 2 1 -D corners=2 -D 'fin_side="-y"' -D fin_t=$t; done
