#!/bin/sh
# install.sh <builddir> — copy the rendered theme into the user's home.
# A file already there and not ours is kept as <file>.pre-cleanbe, once.
# Running it again changes nothing.
set -eu
build=$1
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
state=$data/cleanbe
list=$state/installed
mkdir -p "$state"; touch "$list"
log=$(mktemp); trap 'rm -f "$log"' EXIT

put() {  # put <src> <dest> [mode]
  src=$1 dest=$2 mode=${3:-644}
  if ! { [ -e "$dest" ] && [ "$(cksum < "$src")" = "$(cksum < "$dest")" ]; }; then
    if [ -e "$dest" ] || [ -L "$dest" ]; then
      if ! grep -qxF "$dest" "$list" && [ ! -e "$dest.pre-cleanbe" ]; then
        mv "$dest" "$dest.pre-cleanbe"; echo "kept   $dest.pre-cleanbe"
      else
        rm -f "$dest"
      fi
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"; chmod "$mode" "$dest"
    echo "wrote  $dest" | tee -a "$log"
  fi
  grep -qxF "$dest" "$list" || echo "$dest" >> "$list"
}

tree() {  # tree <subdir-of-build> <destdir> [mode]
  (cd "$build/$1" && find . -type f | sed 's|^\./||' | sort) > "$log.files"
  while IFS= read -r f; do
    put "$build/$1/$f" "$2/$f" "${3:-644}"
  done < "$log.files"
  rm -f "$log.files"
}

for d in labwc waybar quickshell fuzzel mako foot gtk-3.0 gtk-4.0; do tree "$d" "$config/$d"; done
tree themes "$data/themes"
tree bin "$HOME/.local/bin" 755
put "$build/kitty/cleanbe.conf" "$config/kitty/cleanbe.conf"
put "$build/ghostty/cleanbe" "$config/ghostty/themes/cleanbe"

# foot renamed its colour section; use whichever this foot accepts. The
# rewritten file is what `put` compares against next time, so record it.
if command -v foot >/dev/null 2>&1; then
  f=$config/foot/foot.ini
  if ! foot --check-config -c "$f" >/dev/null 2>&1; then
    sed 's/^\[colors-dark\]$/[colors]/' "$build/foot/foot.ini" > "$f"
    foot --check-config -c "$f" >/dev/null 2>&1 \
      || { echo "install: foot rejects $f under both section names" >&2; exit 1; }
    cp "$f" "$build/foot/foot.ini"
  fi
fi

# Terminals that load a theme by reference get one marked line, added once.
hook() {  # hook <file> <line>
  [ -e "$1" ] || { mkdir -p "$(dirname "$1")"; : > "$1"; }
  grep -qF "$2" "$1" || { printf '%s\n' "$2" >> "$1"; echo "hooked $1" | tee -a "$log"; }
}
if command -v kitty >/dev/null 2>&1; then
  hook "$config/kitty/kitty.conf" 'include cleanbe.conf # cleanbe'
fi
if command -v ghostty >/dev/null 2>&1; then
  hook "$config/ghostty/config" 'theme = cleanbe # cleanbe'
fi

# Icon theme: rendered from the drawings in icons/, only when they changed.
if command -v rsvg-convert >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
  r=$(python3 "$(dirname "$0")/../icons/build.py" "$(dirname "$0")/../icons" "$data/icons/CleanBe")
  [ "$r" = UNCHANGED ] || echo "icons  $data/icons/CleanBe" | tee -a "$log"
else
  echo "install: no rsvg-convert or python3, icon theme skipped" >&2
fi

# Tell portal-aware apps (browsers, Electron, libadwaita) the system is dark.
if command -v gsettings >/dev/null 2>&1 && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme Adwaita-dark 2>/dev/null || true
  [ ! -e "$data/icons/CleanBe/index.theme" ] \
    || gsettings set org.gnome.desktop.interface icon-theme CleanBe 2>/dev/null || true
fi

echo "install: $(wc -l < "$log" | tr -d ' ') changed"
