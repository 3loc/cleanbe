# cleanbe

A grey-and-yellow [labwc](https://labwc.github.io/) desktop in the spirit of
BeOS. Wayland only. One `make install`.

![cleanbe desktop](docs/desktop.png)

- Windows that ask the compositor for a frame get one: a yellow title bar when
  focused, grey when not, a close box on the left and a zoom box on the right.
  Square corners.
- The wallpaper is near-black with `<host><user>` set small in the bottom-right
  corner — host in yellow, user in grey — rendered for your machine and screen.
- The bar is one grey bevelled strip across the top that reserves its own
  space: one cell per open app with its icon, named desktops in the middle,
  then address, volume, tray, date and clock. Scroll on the volume to change
  it, click to mute.
- The desktop shows Home, disk, Trash and whatever is in `~/Desktop`, the
  same folder your file manager calls Desktop. Double-click opens; a
  `.desktop` launcher put there shows as its app. Those and the folder, file
  and device icons in your apps are BeOS-style drawings.
- One accent colour. Everything else is grey.

## Install

```sh
git clone https://github.com/3loc/cleanbe
cd cleanbe
make install
```

`make install` does three things:

1. Installs what is missing with `pacman`, `apt-get` or `dnf`: labwc, waybar,
   fuzzel, mako, swaybg, foot, ImageMagick, fontconfig, wlr-randr, librsvg,
   python and a sans font, plus Quickshell on Arch. If everything is already there it never calls the package manager.
2. Writes the config into `~/.config` and `~/.local`. A file of yours that is
   in the way is kept beside it as `<file>.pre-cleanbe`.
3. Renders the icon theme and the wallpaper.

The bar is drawn by [Quickshell](https://quickshell.org/). Where `qs` is not
installed (apt and dnf do not package it), a plain waybar strip stands in.

Then log out and choose the **labwc** session, or run `make reload` inside a
running labwc session. Running `make install` again changes nothing.

`make uninstall` removes every file it wrote and puts yours back.

## What it configures

| Program | File |
|---|---|
| labwc | `~/.config/labwc/{rc.xml,themerc-override,autostart,environment,menu.xml}` |
| labwc buttons | `~/.local/share/themes/CleanBe/labwc/` |
| bar | `~/.config/quickshell/cleanbe/shell.qml` |
| waybar (stand-in bar) | `~/.config/waybar/{config.jsonc,style.css}` |
| icons | `~/.local/share/icons/CleanBe/`, selected through gsettings |
| fuzzel | `~/.config/fuzzel/fuzzel.ini` |
| mako | `~/.config/mako/config` |
| foot | `~/.config/foot/foot.ini` |
| kitty | `~/.config/kitty/cleanbe.conf`, plus one `include` line in `kitty.conf` if kitty is installed |
| ghostty | `~/.config/ghostty/themes/cleanbe`, plus one `theme =` line in `config` if ghostty is installed |
| GTK 3 / 4 | `~/.config/gtk-{3,4}.0/{settings.ini,gtk.css}`, and `color-scheme prefer-dark` through gsettings |
| wallpaper | `~/.local/bin/cleanbe-wallpaper` → `~/.local/share/cleanbe/wallpaper.png` |

## Keys

| Key | Action |
|---|---|
| Super+Return | terminal (`$TERMINAL`, else foot) |
| Super+Space | launcher |
| Super+Q | close window |
| Super+F | zoom (maximise) |
| Super+1…4 | go to desktop |
| Super+Shift+1…4 | send window to desktop |
| Super+Shift+B | toggle the frame on the focused window |
| Super+Shift+R | reload labwc config |
| Super+Shift+E | log out |

labwc's own defaults (Alt+Tab, Super+arrows and so on) still apply.

## Colours

All colours are in [`palette`](palette), one `name=rrggbb` per line. Files
under `src/` refer to them as `@name@`. Change a value, then:

```sh
make install reload
```

## Wallpaper

```sh
cleanbe-wallpaper              # this host, this user, this screen
cleanbe-wallpaper 3440x1440    # a given size
CLEANBE_HOST=box CLEANBE_USER=me cleanbe-wallpaper
```

## Limits

- labwc draws a full-width title bar. The short BeOS tab that only spans the
  title is not possible.
- Apps that draw their own header (browsers, Electron apps) keep it and get no
  frame, so they do not end up with two bars. Super+Shift+B adds it per window.
- X11 is not configured. Apps that only speak X11 run through Xwayland if your
  labwc has it; cleanbe does not theme them further.

## Test

`make test` installs into a throwaway Arch container, starts a headless labwc
session, checks that the bar, wallpaper, notifications and a terminal are
running and the icon theme was rendered, takes a screenshot to `test/out/desktop.png`, then uninstalls and
checks your original files came back. Needs docker.

## Licence

MIT. See [LICENSE](LICENSE). The icon drawings and the sixteen terminal
colours are from [Olo](https://github.com/benmyles/olo) (MIT); see
[icons/NOTICE.md](icons/NOTICE.md).
