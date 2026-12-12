# cleanbe — a grey-and-yellow labwc desktop, Wayland only.
#
#   make install     everything: packages if missing, config, colours, wallpaper
#   make uninstall   remove it and restore the files it set aside
#   make reload      apply to the running session without closing a window
#   make wallpaper   re-render the wallpaper for this host, user and screen
#   make check       offline lint: colour tokens, XML, shell syntax
#   make test        full install in a throwaway Arch container + screenshot
#
# Colours live in ./palette; edit, then `make install reload`.

SHELL := /bin/sh
BUILD := build
SRC   := $(shell find src -type f)
BIN   := $(HOME)/.local/bin

.PHONY: all help deps install uninstall wallpaper reload check test clean

all: $(BUILD)/.stamp

help:
	@sed -n 's/^#   //p' Makefile

$(BUILD)/.stamp: palette tools/render.sh $(SRC)
	./tools/render.sh palette src $(BUILD)
	@touch $@

deps:
	./tools/deps.sh

install: all deps
	./tools/install.sh $(BUILD)
	"$(BIN)/cleanbe-wallpaper" --ensure
	@echo "Log out and pick the labwc session, or run: make reload"

uninstall:
	./tools/uninstall.sh

wallpaper:
	"$(BIN)/cleanbe-wallpaper"

reload:
	-labwc --reconfigure
	-pkill -USR2 -x waybar
	-if command -v qs >/dev/null 2>&1; then qs kill -c cleanbe; pkill -x waybar; (qs -c cleanbe >/dev/null 2>&1 &); fi
	-makoctl reload
	-pkill -x swaybg
	"$(BIN)/cleanbe-wallpaper" --ensure
	(swaybg -m fill -i "$${XDG_DATA_HOME:-$$HOME/.local/share}/cleanbe/wallpaper.png" >/dev/null 2>&1 &)

check: all
	@for f in tools/*.sh test/*.sh $(BUILD)/bin/cleanbe-wallpaper $(BUILD)/labwc/autostart; do \
	  sh -n $$f || exit 1; done
	@python3 -c "import sys,xml.dom.minidom as m;[m.parse(f) for f in sys.argv[1:]]" \
	  $(BUILD)/labwc/rc.xml $(BUILD)/labwc/menu.xml $(BUILD)/themes/CleanBe/labwc/*.svg
	@python3 -m py_compile icons/build.py
	@awk -F"\t" '!/^#/ && NF { f="icons/svg/" $$3 ".svg"; if ((getline l < f) < 0) { print "check: map.tsv names missing drawing " f; bad=1 } close(f) } END { exit bad }' icons/map.tsv
	@echo "check: ok"

test:
	./test/run.sh

clean:
	rm -rf $(BUILD)
