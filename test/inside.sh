#!/bin/sh
# test/inside.sh — runs as the unprivileged user inside the test container.
set -eu
cd "$HOME/cleanbe"
fail() { echo "FAIL: $*" >&2; exit 1; }

make check
make install | tee /tmp/i1
grep -q "kept   $HOME/.config/mako/config.pre-cleanbe" /tmp/i1 || fail "existing mako config was not set aside"
make install | tee /tmp/i2
grep -q "^install: 0 changed" /tmp/i2 || fail "second install was not a no-op"
[ -s "$HOME/.local/share/icons/CleanBe/48x48/places/user-home.png" ] || fail "icon theme not rendered"
[ -s "$HOME/.local/share/cleanbe/wallpaper.png" ] || fail "no wallpaper rendered"
# A flat rectangle is also "a wallpaper": prove the text was actually drawn.
magick "$HOME/.local/share/cleanbe/wallpaper.png" -format %c histogram:info:- | grep -q "srgb(255,203,0)" \
  || fail "wallpaper has no accent-coloured pixels: host/user text missing"
foot --check-config >/dev/null 2>&1 || fail "foot rejects the installed config"

export XDG_RUNTIME_DIR=/tmp/run-user; mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
export WLR_HEADLESS_OUTPUTS=1
# Something for the desktop to show: a launcher, a folder and a file.
mkdir -p "$HOME/Desktop/projects"; : > "$HOME/Desktop/notes.txt"
cp /usr/share/applications/foot.desktop "$HOME/Desktop/"
cat > /tmp/session.sh <<'EOF'
sleep 3
foot --title "Files" --window-size-pixels 760x420 sh -c 'ls --color -l /usr; sleep 30' &
sleep 2
foot --title "Terminal" --window-size-pixels 560x300 sh -c 'printf "\033[33mcleanbe\033[0m \$ ls\n"; ls --color /usr; sleep 30' &
sleep 6
for p in qs swaybg mako foot; do pgrep -x "$p" >/dev/null || echo "DOWN $p" >> /tmp/down; done
grim /tmp/desktop.png
kill "$LABWC_PID"
EOF
timeout 60 dbus-run-session labwc -s "sh /tmp/session.sh" >/tmp/labwc.log 2>&1 || true
[ ! -e /tmp/down ] || fail "not running in the session: $(tr '\n' ' ' < /tmp/down)"
[ -s /tmp/desktop.png ] || fail "no screenshot (see labwc log): $(tail -5 /tmp/labwc.log)"

make uninstall >/dev/null
[ "$(cat "$HOME/.config/mako/config")" = "# mine" ] || fail "uninstall did not restore the original mako config"
[ ! -e "$HOME/.config/labwc/rc.xml" ] || fail "uninstall left rc.xml behind"
[ ! -e "$HOME/.local/share/icons/CleanBe" ] || fail "uninstall left the icon theme behind"
echo "inside: all checks passed"
