#!/bin/sh
# test/run.sh — install cleanbe into a throwaway Arch container, start a
# headless labwc session and take a screenshot to test/out/desktop.png.
# Needs docker. Exits non-zero if any step below does not hold.
set -eu
cd "$(dirname "$0")/.."
mkdir -p test/out
docker run --rm --cap-add SYS_NICE --hostname cleanbe \
  -v "$PWD":/src:ro -v "$PWD/test/out":/out archlinux:latest sh -euc '
  pacman -Syu --noconfirm --needed make python grim zenity sudo >/dev/null 2>&1
  useradd -m user
  cp -r /src /home/user/cleanbe && rm -rf /home/user/cleanbe/build /home/user/cleanbe/test/out
  mkdir -p /home/user/.config/mako && echo "# mine" > /home/user/.config/mako/config
  chown -R user /home/user
  # deps as root (the container has no sudo password), the rest as the user
  (cd /home/user/cleanbe && ./tools/deps.sh >/dev/null 2>&1)
  su user -c "sh -euc /src/test/inside.sh"
  cp /tmp/desktop.png /out/desktop.png && chmod 644 /out/desktop.png
'
echo "test: ok — test/out/desktop.png"
