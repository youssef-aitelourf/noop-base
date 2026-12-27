"""French → English strings for nutrition and coach catalogs."""
from __future__ import annotations

import json
from pathlib import Path

_DATA_PATH = Path(__file__).resolve().parent / "data/noop_fr_en.json"


def _load() -> dict[str, str]:
    return json.loads(_DATA_PATH.read_text(encoding="utf-8"))


def translate_french_string(fr: str) -> str:
    data = _load()
    if fr not in data:
        raise KeyError(f"Missing English for catalog key: {fr!r}")
    return data[fr]