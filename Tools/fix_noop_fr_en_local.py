#!/usr/bin/env python3
"""Fix English values where they still match French (no API)."""
from __future__ import annotations

import json
import re
from pathlib import Path

PATH = Path(__file__).resolve().parent / "data/noop_fr_en.json"

_TOKEN = re.compile(r"%[@lld]+")

_REPLACEMENTS: list[tuple[str, str]] = [
    ("aliments ajoutés", "foods added"),
    ("derniers jours :", "last days:"),
    ("dernières nuits :", "last nights:"),
    ("pas de mesure.", "no measurement."),
    ("pas de mesure", "no measurement"),
    ("kcal au-dessus", "kcal over"),
    ("kcal restantes", "kcal left"),
    ("kcal dépensées", "kcal burned"),
    ("kcal, estimées", "kcal, estimated"),
    ("g au-dessus", "g over"),
    ("dépensées", "burned"),
    ("en moyenne", "on average"),
    ("par jour", "per day"),
    ("sur %lld", "of %lld"),
    ("sur %@", "of %@"),
    ("sur %lld) g", "of %lld g"),
    ("sur %@ g", "of %@ g"),
    ("sur %@) g de protéines", "of %@ g protein"),
    ("de protéines", "protein"),
    ("derniers jours", "last days"),
    ("dernières nuits", "last nights"),
    ("semaines", "weeks"),
    (" jours", " days"),
    (" jours,", " days,"),
    (" mois", " months"),
    (" an", " year"),
    ("répétitions", "reps"),
    ("séries", "sets"),
    ("estimé", "estimated"),
    ("Ajouter", "Add"),
    ("Annuler", "Cancel"),
    ("Enregistrer", "Save"),
    ("Modifier", "Edit"),
    ("Inchangé", "Unchanged"),
    ("Actif", "Active"),
    ("Inactif", "Inactive"),
    ("Messages du", "Messages from"),
    ("Modèle :", "Model:"),
    ("Code-barres :", "Barcode:"),
    ("Source :", "Source:"),
    ("Quantité :", "Quantity:"),
    ("Total :", "Total:"),
    ("Supprimé :", "Deleted:"),
    ("Étape", "Step"),
    ("Enregistré le", "Logged on"),
    (" à ", " at "),
    ("Introuvable dans la base : « %@ »", "Not found in database: “%@”"),
    ("Il reste", "Remaining"),
    ("aliment à ajouter", "food to add"),
    ("aliments à ajouter", "foods to add"),
    ("Plus bas", "Lowest"),
    ("plus haut", "highest"),
    ("moyenne", "average"),
    ("dernière valeur", "last value"),
    ("Aucune mesure sur", "No measurement on"),
    ("%lld jours", "%lld days"),
    ("Zone", "Zone"),
    ("Objectif P/C/L :", "P/C/F target:"),
    ("Coach réfléchit…", "Coach is thinking…"),
]


def has_french(s: str) -> bool:
    return bool(re.search(r"[àâäéèêëïîôùûüç]", s)) or any(
        w in s
        for w in (
            "Ajouter",
            "Annuler",
            "sur ",
            "jours",
            "semaines",
            "dépensées",
            "au-dessus",
            "restantes",
            "estimées",
            "aliment",
            "repas",
            "Connecte",
            "réglages",
        )
    )


def localize(fr: str) -> str:
    en = fr
    for a, b in sorted(_REPLACEMENTS, key=lambda t: -len(t[0])):
        en = en.replace(a, b)
    return en


def main() -> None:
    data: dict[str, str] = json.loads(PATH.read_text(encoding="utf-8"))
    fixed = 0
    for fr, en in list(data.items()):
        candidate = localize(fr)
        needs = en == fr or has_french(en)
        if needs and candidate != en:
            data[fr] = candidate
            fixed += 1
    # Drop bogus keys from bad Swift extraction (rewritten in source).
    for bogus in ("%@.localizedName), %@)",):
        data.pop(bogus, None)
    PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    bad = [k for k, v in data.items() if v == k and has_french(k)]
    print("fixed", fixed, "remaining en==fr", len(bad))


if __name__ == "__main__":
    main()