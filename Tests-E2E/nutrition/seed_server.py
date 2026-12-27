#!/usr/bin/env python3
"""Profile, goals, and an optional barcode food for nutrition Maestro accounts."""
import datetime
import json
import sys
import uuid
import time
import urllib.error
import urllib.request

base, password, email = sys.argv[1], sys.argv[2], sys.argv[3]
barcode = sys.argv[4] if len(sys.argv) > 4 else ""


def call(method, path, body=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    data = json.dumps(body).encode() if body is not None else None
    request = urllib.request.Request(base + path, data, headers, method=method)
    with urllib.request.urlopen(request, timeout=30) as answer:
        return json.loads(answer.read() or "null")


for attempt in range(90):
    try:
        token = call(
            "POST",
            "/v1/auth/login",
            {"email": email, "password": password, "device": "iPhone 17 Pro"},
        )["token"]
        break
    except (OSError, urllib.error.HTTPError):
        if attempt == 89:
            raise
        time.sleep(1)

call(
    "PUT",
    "/v1/profile",
    {"height_cm": 175, "birth_date": "1995-06-15", "sex": "unspecified"},
    token,
)
call(
    "PUT",
    "/v1/goals",
    {
        "start_date": datetime.date.today().isoformat(),
        "protein": 140,
        "net_carbs": 240,
        "fat": 70,
    },
    token,
)

if barcode:
    call(
        "PUT",
        "/v1/custom-foods",
        {
            "id": str(uuid.uuid4()),
            "name": "Nutella E2E",
            "brand": "Ferrero",
            "kcal": 539,
            "protein": 6.3,
            "net_carbs": 57.5,
            "fat": 30.9,
            "alcohol": 0,
            "unit": "g",
            "portion_label": "cuillère",
            "portion_grams": 15,
            "barcode": barcode,
        },
        token,
    )