#!/bin/bash
# A4 end-to-end: made-up WHOOP 4.0 packets -> RawJournal .nraw -> real Noop 1 local server ->
# archived .nraw -> read_raw.py -> whoop-decode, with the same values at both ends.
#
# Starts a temporary copy of noop-1-lecture/server/scripts/dev.sh (data in a temp folder, test account),
# stops it on exit, and never touches tracked files in noop-1-lecture or noop-whoop.
set -euo pipefail

noop_dir="$(cd "$(dirname "$0")/.." && pwd)"
projets="$(cd "$noop_dir/.." && pwd)"
noop1="$projets/noop-1-lecture"
whoop_build="$projets/noop-whoop/server/build"

if [ ! -f "$whoop_build/foods.db" ]; then
    echo "raw-e2e: missing $whoop_build/foods.db (read-only Noop 1 data)" >&2
    exit 1
fi

# The link asked by PLAN.md A4 (build/ is ignored by Git).
mkdir -p "$noop1/server/build"
ln -sfn "$whoop_build/foods.db" "$noop1/server/build/foods.db"

if lsof -nP -iTCP:8765 -sTCP:LISTEN >/dev/null 2>&1; then
    echo "raw-e2e: port 8765 is already in use; stop the other local server first" >&2
    exit 1
fi

tmp="$(mktemp -d "${TMPDIR:-/tmp}/noop-raw-e2e.XXXXXX")"
server_pid=""

cleanup() {
    status=$?
    trap - EXIT
    if [ -n "$server_pid" ]; then
        python3 - "$server_pid" <<'PY' 2>/dev/null || true
import os, signal, sys
try:
    os.killpg(int(sys.argv[1]), signal.SIGTERM)
except ProcessLookupError:
    pass
PY
        for _ in 1 2 3 4 5; do
            kill -0 "$server_pid" 2>/dev/null || break
            sleep 1
        done
        if kill -0 "$server_pid" 2>/dev/null; then
            python3 - "$server_pid" <<'PY' 2>/dev/null || true
import os, signal, sys
try:
    os.killpg(int(sys.argv[1]), signal.SIGKILL)
except ProcessLookupError:
    pass
PY
        fi
        wait "$server_pid" 2>/dev/null || true
    fi
    if [ "${KEEP_TMP:-0}" = "1" ]; then
        echo "raw-e2e: kept $tmp"
    else
        rm -rf "$tmp"
    fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Run the real dev.sh in a temporary copy so its build/ data stays in $tmp.
mkdir -p "$tmp/server"
rsync -a --exclude build --exclude '__pycache__' --exclude '.pytest_cache' "$noop1/server/" "$tmp/server/"
mkdir -p "$tmp/server/build"
ln -sfn "$whoop_build/foods.db" "$tmp/server/build/foods.db"
chmod +x "$tmp/server/scripts/dev.sh"

python3 - "$tmp/server/scripts/dev.sh" >"$tmp/server.log" 2>&1 <<'PY' &
import os, sys
os.setsid()
os.execv(sys.argv[1], sys.argv[1:])
PY
server_pid=$!

ready=0
for _ in $(seq 1 120); do
    if curl -fsS http://127.0.0.1:8765/health >"$tmp/health.json" 2>/dev/null; then
        ready=1
        break
    fi
    if ! kill -0 "$server_pid" 2>/dev/null; then
        break
    fi
    sleep 1
done
if [ "$ready" != "1" ]; then
    echo "raw-e2e: local server did not become healthy" >&2
    cat "$tmp/server.log" >&2 || true
    exit 1
fi
echo "raw-e2e: local server ready at http://127.0.0.1:8765 ($(cat "$tmp/health.json"))"

swift run --package-path "$noop_dir/Tests-E2E/RawE2E" raw-e2e \
    "$tmp/journal" "http://127.0.0.1:8765" "test@example.com" "mot-de-passe-de-test" "$tmp/report.json"

raw_dir="$tmp/server/build/raw"
archived_count="$(find "$raw_dir" -type f -name '*.nraw' | wc -l | tr -d ' ')"
if [ "$archived_count" != "2" ]; then
    echo "raw-e2e: expected 2 archived .nraw files, found $archived_count" >&2
    find "$raw_dir" -type f >&2 || true
    exit 1
fi

echo "raw-e2e: read_raw.py on $raw_dir"
python3 "$noop1/server/scripts/read_raw.py" "$raw_dir" --capture "$tmp/capture.json" | tee "$tmp/read_raw.out"

python3 - "$tmp/read_raw.out" "$tmp/capture.json" "$tmp/report.json" "$raw_dir" <<'PY'
import json, pathlib, struct, sys, zlib

read_out = pathlib.Path(sys.argv[1]).read_text()
capture_path = pathlib.Path(sys.argv[2])
report = json.loads(pathlib.Path(sys.argv[3]).read_text())
raw_dir = pathlib.Path(sys.argv[4])

# 1. read_raw.py counts: one masked reply, two notes, two received, one sent, three whole packets.
required = [
    "masked: 1",
    "note: 2",
    "received: 2",
    "sent: 1",
    "packets of type 36 on channel 3: 1",
    "packets of type 43 on channel 5: 1",
    "packets of type 47 on channel 5: 1",
]
for line in required:
    if line not in read_out.splitlines():
        raise SystemExit(f"raw-e2e: read_raw.py output missing {line!r}:\n{read_out}")

# 2. The masked key is zeros in the archived .nraw, and the fake non-zero key is absent.
fake_secret = bytes.fromhex(report["fake_secret_hex"])
if len(fake_secret) != 54 or not any(fake_secret) or 0 in fake_secret:
    raise SystemExit("raw-e2e: bad synthetic key in report")
files = sorted(raw_dir.rglob("*.nraw"))
if len(files) != 2:
    raise SystemExit(f"raw-e2e: expected 2 archived files, got {files}")
masked_checked = False
for path in files:
    packed = path.read_bytes()
    if fake_secret in packed:
        raise SystemExit(f"raw-e2e: fake key bytes present in stored file {path.name}")
    content = zlib.decompress(packed, wbits=-15)
    if fake_secret in content:
        raise SystemExit(f"raw-e2e: fake key bytes present in unpacked content {path.name}")
    offset = len(b"NOOPRAW1")
    while offset < len(content):
        marker, kind, channel, length, _sequence, _phone_ms = struct.unpack_from("<BBHIQq", content, offset)
        end = offset + 24 + length
        payload = content[offset + 24:end]
        crc_ok = zlib.crc32(content[offset:end]) == int.from_bytes(content[end:end + 4], "little")
        if marker != 0xA7 or not crc_ok:
            raise SystemExit(f"raw-e2e: damaged record in {path.name}")
        if kind == 5 and channel == 3 and len(payload) >= 144 and payload[0] == 0xAA and payload[4] == 0x24 and payload[6] == 35:
            if len(payload) != 144:
                raise SystemExit("raw-e2e: hello reply frame has wrong length")
            if payload[33:87] != bytes(54):
                raise SystemExit("raw-e2e: secret bytes 33..<87 are not all zeros in archived .nraw")
            masked_checked = True
        offset = end + 4
    if offset != len(content):
        raise SystemExit(f"raw-e2e: trailing bytes in {path.name}")
if not masked_checked:
    raise SystemExit("raw-e2e: masked hello reply not found in archived .nraw files")

# 3. capture.json carries the history packet at the exact phone timestamp.
capture = json.loads(capture_path.read_text())
if len(capture) != 3:
    raise SystemExit(f"raw-e2e: expected 3 captured packets, got {len(capture)}")
if capture[1]["ts_ms"] != report["hist_phone_ms"]:
    raise SystemExit(f"raw-e2e: capture ts_ms {capture[1]['ts_ms']} != {report['hist_phone_ms']}")
print("raw-e2e: archived .nraw checks ok (secret bytes 33..<87 are zeros, fake key absent)")
PY

echo "raw-e2e: whoop-decode"
swift run --package-path "$noop_dir/Packages/WhoopProtocol" whoop-decode --family whoop4 "$tmp/capture.json" \
    >"$tmp/decoded.txt" 2>"$tmp/decoded.err"
cat "$tmp/decoded.txt"
cat "$tmp/decoded.err" >&2

python3 - "$tmp/decoded.txt" "$tmp/report.json" "$tmp/capture.json" <<'PY'
import json, pathlib, re, sys

text = pathlib.Path(sys.argv[1]).read_text()
lines = text.splitlines()
report = json.loads(pathlib.Path(sys.argv[2]).read_text())
capture = json.loads(pathlib.Path(sys.argv[3]).read_text())
heart_rate = report["heart_rate"]
hist_unix = report["hist_unix"]

# Split the text dump into per-frame blocks (each starts with "[n] whoop4 ...").
blocks = []
for line in lines:
    if re.match(r"^\[\d+\] ", line):
        blocks.append([line])
    elif blocks:
        blocks[-1].append(line)

def block_for(type_name):
    found = [block for block in blocks if f"type={type_name} " in block[0] + " "]
    if len(found) != 1:
        raise SystemExit(f"raw-e2e: expected one {type_name} frame, got {len(found)}")
    return found[0]

hist = block_for("HISTORICAL_DATA")
if "ok=true" not in hist[0] or "crc=ok" not in hist[0]:
    raise SystemExit(f"raw-e2e: historical frame is not intact: {hist[0]}")
if "seq=24" not in hist[0]:
    raise SystemExit(f"raw-e2e: historical frame version/seq is not 24: {hist[0]}")

fields = {}
for line in hist[1:]:
    match = re.match(r"\s+(\d+)\s+([a-zA-Z0-9_\[\]]+)\s+=\s+(\S+)", line)
    if match:
        fields[(int(match.group(1)), match.group(2))] = match.group(3)

def require(offset, name, expected):
    actual = fields.get((offset, name))
    if actual != str(expected):
        raise SystemExit(f"raw-e2e: whoop-decode HISTORICAL_DATA {name}@{offset} = {actual!r}, expected {expected}")

require(11, "unix", hist_unix)
require(21, "heart_rate", heart_rate)
require(22, "rr_count", 2)
require(23, "rr[0]", 830)
require(25, "rr[1]", 836)

# The masked hello reply is still recognized as COMMAND_RESPONSE 35 (its CRC is expected to be BAD),
# and the made-up heavy packet is REALTIME_RAW_DATA.
hello = block_for("COMMAND_RESPONSE")
if "GET_HELLO_HARVARD(35)" not in "\n".join(hello):
    raise SystemExit("raw-e2e: hello reply is not COMMAND_RESPONSE 35")
block_for("REALTIME_RAW_DATA")
# Historical frame is capture entry #1; its hex must decode to the exact invented values.
if not capture[1]["hex"].startswith("aa"):
    raise SystemExit("raw-e2e: bad capture entry")
print(f"raw-e2e: whoop-decode values ok (heart_rate={heart_rate}, unix={hist_unix}, hist_version=24)")
PY

echo "raw-e2e: PASS"
