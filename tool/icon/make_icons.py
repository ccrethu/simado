#!/usr/bin/env python3
"""Writes the app's icon files for every platform from app_icon.svg.

Run from anywhere: python3 tool/icon/make_icons.py
Needs rsvg-convert (librsvg) and Pillow.
"""
import io
import subprocess
from pathlib import Path

from PIL import Image

here = Path(__file__).resolve().parent
app = here.parent.parent
svg = (here / "app_icon.svg").read_text()


def png(size):
    """The icon drawn at size x size pixels (each size from the drawing
    itself, not scaled down from a larger picture)."""
    out = subprocess.run(
        ["rsvg-convert", "-w", str(size), "-h", str(size)],
        input=svg.encode(),
        stdout=subprocess.PIPE,
        check=True,
    ).stdout
    return Image.open(io.BytesIO(out)).convert("RGBA")


def save(size, path):
    target = app / path
    target.parent.mkdir(parents=True, exist_ok=True)
    png(size).save(target)


# Windows: the program's icon (Explorer, taskbar, desktop, installer).
sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
images = [png(s) for s in sizes]
images[-1].save(
    app / "windows/runner/resources/app_icon.ico",
    format="ICO",
    sizes=[(s, s) for s in sizes],
    append_images=images[:-1],
)

# Linux: the window's icon, beside the program's data.
save(256, "linux/runner/resources/app_icon.png")

# macOS.
for s in [16, 32, 64, 128, 256, 512, 1024]:
    save(s, f"macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{s}.png")
