#!/usr/bin/env python3
"""Rewrite nutritionLabel/Text calls that embed Swift interpolation to catalog format strings."""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NUTRITION = ROOT / "StrandiOS/Nutrition"

CALL = re.compile(
    r"nutrition(?P<kind>Label|Text)\(\s*\"(?P<body>(?:[^\"\\]|\\.)*)\"\s*\)"
)
INTERP = re.compile(r"\\\(((?:[^()]|\([^)]*\))*)\)")


def placeholder(expr: str) -> str:
    expr = expr.strip()
    if re.search(r"\b(Int|count|Count|index|passed|remaining|surplus|days|weeks|months|age|zones|zone)\b", expr):
        return "%lld"
    if "Int(" in expr or ".count" in expr or "+ 1" in expr:
        return "%lld"
    if re.search(r"\b(pendingCount|addedCount|averagedDays|days|sets|reps)\b", expr):
        return "%lld"
    return "%@"


def rewrite_call(match: re.Match[str]) -> str:
    body = match.group("body")
    if "\\(" not in body:
        return match.group(0)
    args: list[str] = []

    def repl(m: re.Match[str]) -> str:
        args.append(m.group(1).strip())
        return placeholder(m.group(1))

    fmt = INTERP.sub(repl, body)
    kind = match.group("kind")
    fn = "nutritionFormatted" if kind == "Label" else "nutritionFormatString"
    arg_list = ", ".join(args)
    return f'{fn}("{fmt}", {arg_list})'


def rewrite_file(path: Path) -> bool:
    text = path.read_text(encoding="utf-8")
    new_text = CALL.sub(rewrite_call, text)
    if new_text != text:
        path.write_text(new_text, encoding="utf-8")
        return True
    return False


def main() -> None:
    changed = 0
    for path in NUTRITION.rglob("*.swift"):
        if rewrite_file(path):
            changed += 1
            print("updated", path.relative_to(ROOT))
    print("files", changed)


if __name__ == "__main__":
    main()