#!/bin/sh
# deps.sh — install the programs cleanbe configures, if any are missing.
# Touches the package manager (and asks for sudo) only when something is.
set -eu
missing=
for c in labwc waybar fuzzel mako swaybg foot fc-match wlr-randr rsvg-convert python3; do
  command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
done
command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1 || missing="$missing imagemagick"
if command -v fc-match >/dev/null 2>&1; then
  fc-match -f '%{file}' sans-serif 2>/dev/null | grep -q . || missing="$missing font"
fi
# The bar. Packaged on Arch; elsewhere waybar stands in (see labwc/autostart).
if command -v pacman >/dev/null 2>&1; then
  command -v qs >/dev/null 2>&1 || missing="$missing quickshell"
fi
[ -n "$missing" ] || { echo "deps: all present"; exit 0; }
echo "deps: missing:$missing"

as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }
if command -v pacman >/dev/null 2>&1; then
  as_root pacman -S --needed --noconfirm labwc waybar fuzzel mako swaybg foot \
    imagemagick fontconfig wlr-randr ttf-dejavu librsvg python quickshell
elif command -v apt-get >/dev/null 2>&1; then
  as_root apt-get update
  as_root apt-get install -y labwc waybar fuzzel mako-notifier swaybg foot \
    imagemagick fontconfig wlr-randr fonts-dejavu-core librsvg2-bin python3
elif command -v dnf >/dev/null 2>&1; then
  as_root dnf install -y labwc waybar fuzzel mako swaybg foot \
    ImageMagick fontconfig wlr-randr dejavu-sans-fonts librsvg2-tools python3
else
  echo "deps: no pacman, apt-get or dnf here — install by hand:$missing" >&2
  exit 1
fi
