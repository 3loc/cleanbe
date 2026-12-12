#!/bin/sh
# uninstall.sh — remove what install.sh wrote and put back what it set aside.
# Only paths recorded in the install list are touched.
set -eu
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
list=$data/cleanbe/installed
[ -r "$list" ] || { echo "uninstall: nothing recorded at $list"; exit 0; }
while IFS= read -r dest; do
  [ -n "$dest" ] || continue
  rm -f "$dest"
  if [ -e "$dest.pre-cleanbe" ] || [ -L "$dest.pre-cleanbe" ]; then
    mv "$dest.pre-cleanbe" "$dest"; echo "restored $dest"
  else
    echo "removed  $dest"
    rmdir -p "$(dirname "$dest")" 2>/dev/null || true
  fi
done < "$list"
for f in "$config/kitty/kitty.conf" "$config/ghostty/config"; do
  if [ -f "$f" ]; then sed -i '/# cleanbe$/d' "$f"; fi
done
if [ -e "$data/icons/CleanBe/index.theme" ]; then
  rm -rf "$data/icons/CleanBe"; echo "removed  $data/icons/CleanBe"
fi
rm -f "$list" "$data/cleanbe/wallpaper.png" "$data/cleanbe/wallpaper.png.stamp"
rmdir "$data/cleanbe" 2>/dev/null || true
echo "uninstall: done"
