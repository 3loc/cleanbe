#!/bin/sh
# render.sh <palette> <srcdir> <outdir> — expand @name@ / @name:x@ tokens.
# Fails if any token is left over: a typo must not ship as a literal "@bg@".
set -eu
pal=$1 src=$2 out=$3
script=$(mktemp); trap 'rm -f "$script"' EXIT
awk -F= '/^[a-z][a-z0-9_]*=[0-9a-fA-F]{6}$/ {
  printf "s/@%s@/#%s/g\ns/@%s:x@/%s/g\n", $1, $2, $1, $2 }' "$pal" > "$script"
[ -s "$script" ] || { echo "render: no colours parsed from $pal" >&2; exit 1; }
rm -rf "$out"
(cd "$src" && find . -type f) | while IFS= read -r f; do
  mkdir -p "$out/$(dirname "$f")"
  sed -f "$script" "$src/$f" > "$out/$f"
done
if grep -rnE '@[a-z][a-z0-9_]*(:x)?@' "$out"; then
  echo "render: unresolved colour tokens above" >&2; exit 1
fi
