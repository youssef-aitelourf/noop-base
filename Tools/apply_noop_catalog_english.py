#!/usr/bin/env python3
"""Apply French-source catalogs with real English localizations."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "Tools"))
from noop_fr_en import translate_french_string  # noqa: E402

NUTRITION_CATALOG = ROOT / "StrandiOS/Nutrition/Nutrition.xcstrings"
COACH_CATALOG = ROOT / "StrandiOS/Coach/Coach.xcstrings"
MAPS_PATH = ROOT / "Tools/data/noop_en_maps.json"


def swift_interp_to_fmt(key: str) -> str:
    def repl(m):
        expr = m.group(1)
        if re.search(
            r"\b(Int|count|Count|index|passed|remaining|surplus|days|weeks|months|age|protein|netCarbs|fat|percent)\b",
            expr,
        ):
            return "%lld"
        if "Int(" in expr:
            return "%lld"
        return "%@"
    return re.sub(r"\\\(([^)]+)\)", repl, key)


def entry(fr: str, en: str) -> dict:
    return {
        "localizations": {
            "fr": {"stringUnit": {"state": "translated", "value": fr}},
            "en": {"stringUnit": {"state": "translated", "value": en}},
        }
    }


def collect_swift_literal_keys_from(relative: str) -> set[str]:
    prefix = "coach" if "Coach" in relative else "nutrition"
    table = "Coach" if "Coach" in relative else "Nutrition"
    keys: set[str] = set()
    helper = re.compile(rf'{prefix}(?:Label|Text|Formatted|FormatString)\(\s*"([^"]+)"')
    localized = re.compile(rf'String\(localized:\s*"([^"]+)",\s*table:\s*"{table}"')
    for path in (ROOT / relative).rglob("*.swift"):
        text = path.read_text(encoding="utf-8")
        for pattern in (helper, localized):
            for match in pattern.finditer(text):
                keys.add(swift_interp_to_fmt(match.group(1)))
    return keys


def rebuild_catalog(path: Path, key_set: set[str]) -> tuple[int, int]:
    strings: dict[str, dict] = {}
    same = 0
    for fmt in sorted(key_set):
        en = translate_french_string(fmt)
        if en == fmt and re.search(r"[àâäéèêëïîôùûüç]", fmt):
            same += 1
        strings[fmt] = entry(fmt, en)
    catalog = {"sourceLanguage": "fr", "strings": strings, "version": "1.0"}
    path.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return len(strings), same


def load_legacy(path: Path) -> dict[str, dict]:
    raw = json.loads(path.read_text(encoding="utf-8"))
    return raw.get("strings", {})


def main() -> None:
    nut_keys = collect_swift_literal_keys_from("StrandiOS/Nutrition")
    coach_keys = collect_swift_literal_keys_from("StrandiOS/Coach")
    nut_n, nut_bad = rebuild_catalog(NUTRITION_CATALOG, nut_keys)
    coach_n, coach_bad = rebuild_catalog(COACH_CATALOG, coach_keys)
    print(f"nutrition keys={nut_n} en==fr accents={nut_bad}")
    print(f"coach keys={coach_n} en==fr accents={coach_bad}")


if __name__ == "__main__":
    main()