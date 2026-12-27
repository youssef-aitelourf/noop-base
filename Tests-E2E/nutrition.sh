#!/bin/sh
# Nutrition Maestro flows (signed-out gate today; food DB flows need FOODS_PATH on the server).
set -eu
cd "$(dirname "$0")/.."
app=com.youssefaitelourf.essai.noop
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true
device=$(cat build/e2e-device)
out=$PWD/build/e2e-nutrition
rm -rf "$out"; mkdir -p "$out"
trap 'xcrun simctl shutdown "$device" 2>/dev/null || true' EXIT

xcrun simctl bootstatus "$device" -b >/dev/null
for flow in Tests-E2E/nutrition/*.yaml; do
    name=$(basename "$flow" .yaml)
    if maestro --device "$device" test --test-output-dir "$out/$name" "$flow" >"$out/$name.log" 2>&1; then
        echo "ok      $name"
    else
        echo "FAILED  $name: $(grep -m1 FAILED "$out/$name.log")"; exit 1
    fi
done