"""French → English strings for nutrition and coach catalogs."""
from __future__ import annotations

import json
import re
from pathlib import Path

_DATA_PATH = Path(__file__).resolve().parent / "data/noop_fr_en.json"
_EXACT: dict[str, str] = json.loads(_DATA_PATH.read_text(encoding="utf-8"))

# Manual fixes when machine translation misses nuance or rate limits.
_OVERRIDES: dict[str, str] = {
    "FC au repos": "Resting HR",
    "VFC": "HRV",
    "kcal au-dessus": "kcal over",
    "kcal restantes": "kcal left",
    "kcal dépensées": "kcal burned",
    "en moyenne": "on average",
    "estimées": "estimated",
    "Mot de passe": "Password",
    "Correction": "Adjustment",
    "Portion": "Serving",
    "%@, %@ : pas de mesure.": "%@, %@: no measurement.",
    "%@ : %@ sur %@": "%@: %@ of %@",
    "%@ : %lld sur %lld": "%@: %lld of %lld",
    "Enregistré le %@ à %@": "Logged on %@ at %@",
    "Enregistré le %@) à %@": "Logged on %@ at %@",
    "Ta dépense réelle : environ %@ par jour, à %@ près": "Your actual burn: about %@ per day, within %@.",
    "Moyenne sur %@ : %@": "Average over %@: %@",
    "%@ dépensées": "%@ burned",
    "%lld répétitions": "%lld reps",
    "%lld séries": "%lld sets",
}


def translate_french_string(fr: str) -> str:
    if fr in _OVERRIDES:
        return _OVERRIDES[fr]
    en = _EXACT.get(fr)
    if en is not None:
        return en
    if not re.search(r"[àâäéèêëïîôùûüçÀÂÄÉÈÊËÏÎÔÙÛÜÇ]", fr):
        return fr
    return fr