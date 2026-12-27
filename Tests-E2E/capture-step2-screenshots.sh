#!/bin/sh
# Nutrition + Today home cards screenshot matrix for Step 2 review. Requires Tests-E2E/build.sh first.
set -eu
cd "$(dirname "$0")/.."
app=com.youssefaitelourf.essai.noop
port=8769
server_dir=${NOOP_SERVER_DIR:?noop-whoop/server}
foods=${FOODS_PATH:-$server_dir/build/foods.db}
password=nutrition-e2e-test
email=nutrition@example.com
out=/opt/cursor/artifacts/noop-step2-screenshots
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export MAESTRO_CLI_NO_ANALYTICS=1
mkdir -p "$out"
device=$(cat build/e2e-device)
server_pid=
finish() { [ -z "$server_pid" ] || kill "$server_pid" 2>/dev/null || true; }
trap finish EXIT

export DATABASE_PATH="/tmp/noop-step2-server.db" BACKUPS_DIR="/tmp/noop-step2-backups" FOODS_PATH="$foods"
python="uv run -q --no-project --python 3.12 --with-requirements requirements.txt"
(
    cd "$server_dir"
    printf '%s\n' "$password" | $python python -m app.admin create-user --email "$email" 2>/dev/null || true
    exec env OPENROUTER_API_KEY="${OPENROUTER_API_KEY:-}" \
        $python uvicorn app.main:create_app --factory --host 127.0.0.1 --port $port
) >/tmp/noop-step2-server.log 2>&1 &
server_pid=$!
xcrun simctl bootstatus "$device" -b >/dev/null
for _ in $(seq 60); do curl -s "http://127.0.0.1:$port/health" >/dev/null && break; sleep 0.5; done
/usr/bin/python3 Tests-E2E/nutrition/seed_server.py "http://127.0.0.1:$port" "$password" "$email"

for variant in light-fr dark-fr a11y-fr en-light; do
    xcrun simctl uninstall "$device" $app 2>/dev/null || true
    xcrun simctl install "$device" "build/DD/Build/Products/Debug-iphonesimulator/NOOP Staging.app"
    xcrun simctl spawn "$device" defaults delete $app 2>/dev/null || true
    xcrun simctl spawn "$device" defaults write $app noop.onboarded -bool YES
    xcrun simctl spawn "$device" defaults write $app noop.acceptedTermsVersion 2.0
    xcrun simctl spawn "$device" defaults write $app noop.lastSeenChangelogVersion 12.0.0
    xcrun simctl spawn "$device" defaults write $app noop.account.testServer "http://127.0.0.1:$port"
    xcrun simctl spawn "$device" defaults write $app noop.account.asked -bool YES
    xcrun simctl spawn "$device" defaults write $app noop.coachEnabled -bool NO
    xcrun simctl spawn "$device" defaults write $app noop.liquidTodayEnabled -bool YES
    case "$variant" in
    light-fr)
        xcrun simctl ui "$device" appearance light
        xcrun simctl ui "$device" content_size large
        xcrun simctl spawn "$device" defaults write -g AppleLanguages -array fr-FR
        xcrun simctl spawn "$device" defaults write -g AppleLocale fr_FR
        ;;
    dark-fr)
        xcrun simctl ui "$device" appearance dark
        xcrun simctl ui "$device" content_size large
        xcrun simctl spawn "$device" defaults write -g AppleLanguages -array fr-FR
        ;;
    a11y-fr)
        xcrun simctl ui "$device" appearance light
        xcrun simctl ui "$device" content_size accessibility-extra-extra-extra-large
        xcrun simctl spawn "$device" defaults write -g AppleLanguages -array fr-FR
        ;;
    en-light)
        xcrun simctl ui "$device" appearance light
        xcrun simctl ui "$device" content_size large
        xcrun simctl spawn "$device" defaults write -g AppleLanguages -array en-US
        xcrun simctl spawn "$device" defaults write -g AppleLocale en_US
        ;;
    esac
    variant_out="$out/run-$variant"
    rm -rf "$variant_out"
    maestro --device "$device" test --test-output-dir "$variant_out" \
        -e EMAIL="$email" -e PASSWORD="$password" \
        "Tests-E2E/screenshots/capture-$variant.yaml" >/tmp/maestro-shot-$variant.log 2>&1 \
        || { tail -25 /tmp/maestro-shot-$variant.log; exit 1; }
    find "$variant_out" -name '*.png' -print | while read -r png; do
        cp "$png" "$out/$(basename "$png")"
    done
done
xcrun simctl shutdown "$device" 2>/dev/null || true
ls -la "$out"/*.png