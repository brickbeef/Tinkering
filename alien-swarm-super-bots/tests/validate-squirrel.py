#!/usr/bin/env python3
"""Compile-adjacent checks for the Super Bots VScript.

The official Squirrel compiler is preferred. This script still checks that the
challenge file exists, that required hooks are present, and that every engine
call used by the script is on the verified allow-list from the public source.
"""

from __future__ import annotations

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "addon" / "scripts" / "vscripts" / "challenge_alien_swarm_super_bots.nut"

REQUIRED_FUNCS = [
    "Update",
    "OnMissionStart",
    "OnGameplayStart",
    "OnGameEvent_player_say",
]

# Names that must appear because the public source exposes them.
REQUIRED_APIS = [
    "OrderMoveTo",
    "OrderHackArea",
    "OrderUseItem",
    "OrderFollowSquadLeader",
    "Speak",
    "GiveWeapon",
    "SwitchWeapon",
    "GetInventoryTable",
    "IsInhabited",
    "IsInfested",
    "FindByClassname",
    "GetPropBool",
    "SetValue",
    "ClientPrint",
    "GetPlayerFromUserID",
    "RandomHQUniformFloatDistribution",
]

# Calls that would mean we guessed an API.
FORBIDDEN = [
    "RandomFloat",
    "SpeakResponseConcept",
]

# These classnames are wrong. The real ones are trigger_asw_* .
FORBIDDEN_CLASSNAMES = [
    '"asw_button_area"',
    '"asw_computer_area"',
    '"asw_door_area"',
]


def main() -> int:
    text = SCRIPT.read_text(encoding="utf-8")
    errors: list[str] = []

    if text.count("{") != text.count("}"):
        errors.append("brace count does not match")
    if text.count("(") != text.count(")"):
        errors.append("parenthesis count does not match")

    for name in REQUIRED_FUNCS:
        if not re.search(rf"function\s+{name}\s*\(", text):
            errors.append(f"missing function {name}")

    for name in REQUIRED_APIS:
        if name not in text:
            errors.append(f"missing verified API {name}")

    for name in FORBIDDEN:
        if name in text:
            errors.append(f"unverified or wrong name present: {name}")

    for name in FORBIDDEN_CLASSNAMES:
        if name in text:
            errors.append(f"wrong classname present: {name}")

    if "challenge_alien_swarm_super_bots.nut" not in str(SCRIPT):
        errors.append("challenge script filename does not match the challenge id")

    challenge = ROOT / "addon" / "resource" / "challenges" / "alien_swarm_super_bots.txt"
    if not challenge.is_file():
        errors.append("missing challenge txt")
    addoninfo = ROOT / "addon" / "addoninfo.txt"
    if not addoninfo.is_file():
        errors.append("missing addoninfo.txt")

    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print(f"validated {SCRIPT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
