#!/usr/bin/env python3
"""Write the freedesktop icon theme "CleanBe" from the drawings.

Usage: build.py ASSETS OUT   (ASSETS holds svg/ and map.tsv)

The drawings are Olo's (MIT), each drawn for the size it is shown at: a
drawing marks what shows from a size up (class fromN) and up to one
(uptoN), and its outlines keep one weight. Other renderers don't know the
classes, so each size is rendered here with the style sheet that says
them (after Olo's crates/xdg/src/svg.rs) and written as a PNG.
"""
import hashlib
import os
import subprocess
import sys
import tempfile

SIZES = [16, 24, 32, 48, 64, 96, 128, 256]
STEPS = [16, 24, 32, 48, 64, 96, 128, 256, 512]
CONTEXTS = {"places": "Places", "mimetypes": "MimeTypes", "devices": "Devices", "apps": "Applications", "status": "Status", "actions": "Actions"}
GRID = 64.0


def sheet(px):
    at = max([n for n in STEPS if n <= px] or [STEPS[0]])
    css = ""
    for n in STEPS:
        if at < n:
            css += f".from{n}{{display:none !important}}"
        if at > n:
            css += f".upto{n}{{display:none !important}}"
    w = max(px / 80.0, 1.0) * GRID / px
    return css + f".o{{stroke-width:{w * 2:.3f} !important}}.l{{stroke-width:{w:.3f} !important}}.i{{stroke-width:{w * 0.6:.3f} !important}}"


def main():
    assets, out = sys.argv[1], sys.argv[2]
    rows = []
    with open(os.path.join(assets, "map.tsv")) as f:
        for line in f:
            if line.strip() and not line.startswith("#"):
                rows.append(line.rstrip("\n").split("\t"))

    stamp = hashlib.sha256()
    stamp.update(open(__file__, "rb").read())
    stamp.update(open(os.path.join(assets, "map.tsv"), "rb").read())
    for name in sorted({r[2] for r in rows}):
        stamp.update(open(os.path.join(assets, "svg", name + ".svg"), "rb").read())
    stamp = stamp.hexdigest()

    index = os.path.join(out, "index.theme")
    if os.path.exists(index) and f"X-CleanBe-Drawn={stamp}\n" in open(index).read():
        print("UNCHANGED")
        return 0

    dirs = [f"{px}x{px}/{c}" for px in SIZES for c in CONTEXTS]
    with tempfile.TemporaryDirectory() as tmp:
        for px in SIZES:
            css = os.path.join(tmp, f"{px}.css")
            with open(css, "w") as f:
                f.write(sheet(px))
            done = {}
            for name, context, drawing in rows:
                d = os.path.join(out, f"{px}x{px}", context)
                os.makedirs(d, exist_ok=True)
                png = os.path.join(d, name + ".png")
                if drawing not in done:
                    subprocess.run(
                        ["rsvg-convert", "-w", str(px), "-h", str(px), "--stylesheet", css, "-o", png, os.path.join(assets, "svg", drawing + ".svg")],
                        check=True,
                    )
                    done[drawing] = open(png, "rb").read()
                else:
                    with open(png, "wb") as f:
                        f.write(done[drawing])

    text = "[Icon Theme]\nName=CleanBe\nComment=Olo's drawings (MIT), see NOTICE.md\nInherits=Adwaita,hicolor\n"
    text += f"Directories={','.join(dirs)}\nX-CleanBe-Drawn={stamp}\n"
    for px in SIZES:
        for c, context in CONTEXTS.items():
            text += f"\n[{px}x{px}/{c}]\nSize={px}\nContext={context}\nType=Fixed\n"
    # Last, so a theme half written is written again.
    with open(index + ".new", "w") as f:
        f.write(text)
    os.replace(index + ".new", index)
    print("RENDERED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
