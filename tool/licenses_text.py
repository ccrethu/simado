#!/usr/bin/env python3
"""Writes the licences of everything the app is built from as one text
file, for the installer and the packages (Flutter packs the notices into
the build as NOTICES.Z).

Usage: licenses_text.py <flutter_assets/NOTICES.Z> <out.txt> <version>
"""
import sys
import zlib

notices, out, version = sys.argv[1:4]
# 47: gzip or zlib, whichever the build wrote.
text = zlib.decompress(open(notices, "rb").read(), 47).decode("utf-8")
rule = "-" * 80
parts = [p.strip("\n") for p in text.split("\n" + rule + "\n")]
head = f"""Simado {version}
Copyright (C) 2026 Rene Thuemmler. All rights reserved.

Simado is built with the software listed below ({len(parts)} notices).
Each part names the packages it covers, then their licence. Once
installed, this text is the file Licenses.txt that comes with the program.
"""
body = ("\r\n" + rule + "\r\n").join(
    "\r\n".join(p.splitlines()) for p in [head.strip("\n"), *parts]
)
# With a byte order mark, so Windows programs read it as UTF-8.
with open(out, "w", encoding="utf-8-sig", newline="") as f:
    f.write(body + "\r\n")
