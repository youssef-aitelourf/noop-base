#!/usr/bin/env python3
"""Wire nutrition/coach SwiftUI literals to Nutrition.xcstrings and Coach.xcstrings."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "Tools"))
import i18n_audit as ia  # noqa: E402

NUTRITION_DIR = ROOT / "StrandiOS" / "Nutrition"
COACH_DIR = ROOT / "StrandiOS" / "Coach"
NUTRITION_CATALOG = NUTRITION_DIR / "Nutrition.xcstrings"
COACH_CATALOG = COACH_DIR / "Coach.xcstrings"

EXTRA = ia.swift_custom_call_pattern(
    {"nutritionText", "nutritionLabel", "coachText", "coachLabel", "accountText"}
)

# English for coach literals and shared nutrition status strings added in this batch.
EN_OVERRIDES: dict[str, str] = {
    "Impossible d'enregistrer la séance. Déverrouille ton iPhone et réessaie.": "Could not save the workout. Unlock your iPhone and try again.",
    "Coach IA": "AI coach",
    "Coach réfléchit…": "Coach is thinking…",
    "Clé personnelle": "Personal key",
    "Connecte un compte Noop pour le coach du serveur, ou utilise ta propre clé ci-dessous.": "Sign in to a Noop account for the server coach, or use your own key below.",
    "Inchangé": "Unchanged",
    "Le coach serveur n'est pas disponible sur ce compte.": "The server coach is not available for this account.",
    "Macros": "Macros",
    "Reconnecte-toi pour accepter.": "Sign in again to accept.",
    "Rien ne change tant que tu n'as pas accepté.": "Nothing changes until you accept.",
    "Source du coach": "Coach source",
    "Une limite quotidienne s'applique par compte. Si tu atteins la limite, le coach l'indiquera clairement.": "A daily limit applies per account. The coach will say clearly when you reach it.",
}


def literals_in_folder(folder: Path) -> set[str]:
    found: set[str] = set()
    for path in folder.rglob("*.swift"):
        text = path.read_text(encoding="utf-8")
        for _, lit in ia.swift_string_literals(text, EXTRA):
            if ia.is_probably_ui_text(lit):
                found.add(lit)
    return found


def catalog_entry(fr: str, en: str) -> dict:
    return {
        "localizations": {
            "fr": {"stringUnit": {"state": "translated", "value": fr}},
            "en": {"stringUnit": {"state": "translated", "value": en}},
        }
    }


def merge_catalog(path: Path, literals: set[str], *, english_for: dict[str, str]) -> None:
    catalog = json.loads(path.read_text(encoding="utf-8"))
    strings = catalog.setdefault("strings", {})
    for key in sorted(literals):
        if key in strings:
            en_block = strings[key].get("localizations", {}).get("en", {}).get("stringUnit", {})
            en_val = en_block.get("value", "")
            if en_val == key or not en_val:
                en = english_for.get(key, en_block.get("value", key))
                strings[key].setdefault("localizations", {}).setdefault("en", {}).setdefault(
                    "stringUnit", {}
                ).update({"state": "translated", "value": en})
            continue
        en = english_for.get(key, key)
        strings[key] = catalog_entry(key, en)
    path.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def rewrite_simple_text_calls(folder: Path, label: str) -> int:
    changes = 0
    for path in folder.rglob("*.swift"):
        original = path.read_text(encoding="utf-8")
        if "Text(" not in original:
            continue

        def repl(match: re.Match[str]) -> str:
            literal = match.group(1)
            if "\\(" in literal or "${" in literal:
                return match.group(0)
            return f'{label}("{literal}"{match.group(0)[match.group(0).index(literal) + len(literal) + 1:]}'

        # Only replace bare Text("…") openings
        updated = re.sub(
            r'\bText\(\s*"((?:\\.|[^"\\])*)"\s*\)',
            lambda m: f'{label}("{m.group(1)}")',
            original,
        )
        if updated != original:
            path.write_text(updated, encoding="utf-8")
            changes += 1
    return changes


def main() -> None:
    nut_literals = literals_in_folder(NUTRITION_DIR)
    coach_literals = literals_in_folder(COACH_DIR)
    merge_catalog(NUTRITION_CATALOG, nut_literals, english_for=EN_OVERRIDES)
    if not COACH_CATALOG.exists():
        COACH_CATALOG.write_text(
            json.dumps({"sourceLanguage": "en", "strings": {}, "version": "1.0"}, indent=2) + "\n",
            encoding="utf-8",
        )
    merge_catalog(COACH_CATALOG, coach_literals, english_for=EN_OVERRIDES)

    n = rewrite_simple_text_calls(NUTRITION_DIR, "nutritionLabel")
    c = rewrite_simple_text_calls(COACH_DIR, "coachLabel")
    print(f"nutrition swift files updated: {n}")
    print(f"coach swift files updated: {c}")
    print(f"nutrition catalog keys: {len(json.loads(NUTRITION_CATALOG.read_text())['strings'])}")
    print(f"coach catalog keys: {len(json.loads(COACH_CATALOG.read_text())['strings'])}")


if __name__ == "__main__":
    main()