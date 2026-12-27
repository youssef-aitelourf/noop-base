#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app=com.youssefaitelourf.essai.noop
port=8770
server_dir=${NOOP_SERVER_DIR:?noop-whoop/server}
password=coach-shot-test
email=coach-shot@example.com
out=/opt/cursor/artifacts/noop-step3-screenshots
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export MAESTRO_CLI_NO_ANALYTICS=1
mkdir -p "$out"
device=$(cat build/e2e-device)
server_pid=
finish() { [ -z "$server_pid" ] || kill "$server_pid" 2>/dev/null || true; xcrun simctl shutdown "$device" 2>/dev/null || true; }
trap finish EXIT
export DATABASE_PATH="/tmp/noop-step3-server.db" BACKUPS_DIR="/tmp/noop-step3-backups" FOODS_PATH="${FOODS_PATH:-/tmp/none.db}"
python="uv run -q --no-project --python 3.12 --with-requirements requirements.txt"
(
  cd "$server_dir"
  printf '%s\n' "$password" | $python python -m app.admin create-user --email "$email" 2>/dev/null || true
  exec env OPENROUTER_API_KEY="${OPENROUTER_API_KEY:-}" \
    $python uvicorn app.main:create_app --factory --host 127.0.0.1 --port $port
) >/tmp/noop-step3-server.log 2>&1 &
server_pid=$!
xcrun simctl bootstatus "$device" -b >/dev/null
for _ in $(seq 60); do curl -s "http://127.0.0.1:$port/health" >/dev/null && break; sleep 0.5; done
setup_common() {
  xcrun simctl uninstall "$device" $app 2>/dev/null || true
  xcrun simctl install "$device" "build/DD/Build/Products/Debug-iphonesimulator/NOOP Staging.app"
  xcrun simctl spawn "$device" defaults delete $app 2>/dev/null || true
  xcrun simctl spawn "$device" defaults write $app noop.onboarded -bool YES
  xcrun simctl spawn "$device" defaults write $app noop.acceptedTermsVersion 2.0
  xcrun simctl spawn "$device" defaults write $app noop.lastSeenChangelogVersion 12.0.0
  xcrun simctl spawn "$device" defaults write $app noop.account.testServer "http://127.0.0.1:$port"
  xcrun simctl spawn "$device" defaults write $app noop.account.asked -bool YES
  xcrun simctl spawn "$device" defaults write $app noop.coachEnabled -bool YES
}
shot() {
  variant=$1 yaml=$2 dest=$3
  setup_common
  case "$variant" in
  light-fr)
    xcrun simctl ui "$device" appearance light
    xcrun simctl ui "$device" content_size large
    xcrun simctl spawn "$device" defaults write -g AppleLanguages -array fr-FR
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
    ;;
  esac
  variant_out="$out/run-$variant"
  rm -rf "$variant_out"
  maestro --device "$device" test --test-output-dir "$variant_out" \
    -e EMAIL="$email" -e PASSWORD="$password" "$yaml" >/tmp/maestro-coach-$variant.log 2>&1 \
    || { tail -20 /tmp/maestro-coach-$variant.log; exit 1; }
  png=$(find "$variant_out" -name '*coach*.png' | head -1)
  cp "$png" "$out/$dest"
}
shot light-fr Tests-E2E/screenshots/capture-coach-light-fr.yaml coach-light-fr.png
cp Tests-E2E/screenshots/capture-coach-light-fr.yaml /tmp/cap-dark.yaml
# reuse same flow for other variants (appearance set in shell)
shot dark-fr Tests-E2E/screenshots/capture-coach-light-fr.yaml coach-dark-fr.png
shot a11y-fr Tests-E2E/screenshots/capture-coach-light-fr.yaml coach-a11y-fr.png
shot en-light Tests-E2E/screenshots/capture-coach-light-fr.yaml coach-en-light.png
ls -la "$out"/*.png