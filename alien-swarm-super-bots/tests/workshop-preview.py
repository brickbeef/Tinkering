#!/usr/bin/env python3
"""Check the Workshop preview and staged addon layout."""

from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
PREVIEW = ROOT / "workshop" / "preview.jpg"
ADDON = ROOT / "addon"


def jpeg_size(path: pathlib.Path) -> tuple[int, int]:
    data = path.read_bytes()
    if data[:2] != b"\xff\xd8":
        raise SystemExit(f"{path} is not a JPEG")
    i = 2
    while i < len(data) - 8:
        if data[i] != 0xFF:
            i += 1
            continue
        marker = data[i + 1]
        if marker in (0xC0, 0xC1, 0xC2):
            height = int.from_bytes(data[i + 5 : i + 7], "big")
            width = int.from_bytes(data[i + 7 : i + 9], "big")
            return width, height
        if marker == 0xD8 or marker == 0xD9:
            i += 2
            continue
        length = int.from_bytes(data[i + 2 : i + 4], "big")
        i += 2 + length
    raise SystemExit(f"could not read JPEG size from {path}")


def main() -> int:
    errors: list[str] = []
    if not PREVIEW.is_file():
        errors.append("missing workshop/preview.jpg")
    else:
        width, height = jpeg_size(PREVIEW)
        size = PREVIEW.stat().st_size
        if width * 9 != height * 16:
            errors.append(f"preview is {width}x{height}, not 16:9")
        if size > 1024 * 1024:
            errors.append(f"preview is {size} bytes, over 1 MB")
        print(f"preview {width}x{height} {size} bytes")

    required = [
        ADDON / "addoninfo.txt",
        ADDON / "resource" / "challenges" / "alien_swarm_super_bots.txt",
        ADDON / "scripts" / "vscripts" / "challenge_alien_swarm_super_bots.nut",
    ]
    for path in required:
        if not path.is_file():
            errors.append(f"missing {path.relative_to(ROOT)}")

    if (ADDON / "cfg").exists():
        print("note: addon/cfg is for local installs and is excluded from the Workshop VPK")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print("workshop preview ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
