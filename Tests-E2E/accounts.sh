#!/bin/sh
# Plays the account flow against a local server with made-up accounts. Build first: Tests-E2E/build.sh
# NOOP_SERVER_DIR is the server/ folder of noop-whoop. KEEP=1 leaves the simulator on.
set -eu
cd "$(dirname "$0")/.."
app=com.youssefaitelourf.essai.noop
port=8767
server_dir=${NOOP_SERVER_DIR:?the server/ folder of noop-whoop}
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true
device=$(cat build/e2e-device)
out=$PWD/build/e2e-accounts
rm -rf "$out"; mkdir -p "$out"
server_pid=
finish() {
    [ -z "$server_pid" ] || kill "$server_pid" 2>/dev/null || true
    [ -n "${KEEP:-}" ] || xcrun simctl shutdown "$device" 2>/dev/null || true
}
trap finish EXIT
trap 'exit 1' INT TERM

# No AI key and an empty database: nothing leaves this Mac.
export DATABASE_PATH="$out/server.db" BACKUPS_DIR="$out/backups" FOODS_PATH="${FOODS_PATH:-$out/none.db}"
unset OPENROUTER_API_KEY || true
python="uv run -q --no-project --python 3.12 --with-requirements requirements.txt"
(
    cd "$server_dir"
    echo mot-de-passe-de-test | $python python -m app.admin create-user --email test@example.com
    $python python -m app.admin make-owner --email test@example.com
    exec $python uvicorn app.main:create_app --factory --host 127.0.0.1 --port $port
) >"$out/server.log" 2>&1 &
server_pid=$!
xcrun simctl bootstatus "$device" -b >/dev/null
for _ in $(seq 60); do curl -s "http://127.0.0.1:$port/health" >/dev/null && break; sleep 0.5; done

# An invitation, as its owner would send it.
api=http://127.0.0.1:$port/v1
field() { /usr/bin/python3 -c "import json,sys; print(json.load(sys.stdin)['$1'])"; }
token=$(curl -fs "$api/auth/login" -H 'Content-Type: application/json' \
    -d '{"email":"test@example.com","password":"mot-de-passe-de-test","device":"iPhone 13"}' | field token)
code=$(curl -fs -X POST "$api/invitations" -H "Authorization: Bearer $token" | field code)

xcrun simctl uninstall "$device" $app 2>/dev/null || true
xcrun simctl install "$device" "build/DD/Build/Products/Debug-iphonesimulator/NOOP Staging.app"
# What run.sh wrote outlives the app.
xcrun simctl spawn "$device" defaults delete $app 2>/dev/null || true
xcrun simctl spawn "$device" defaults write $app noop.onboarded -bool YES
xcrun simctl spawn "$device" defaults write $app noop.acceptedTermsVersion 2.0
xcrun simctl spawn "$device" defaults write $app noop.lastSeenChangelogVersion 12.0.0
xcrun simctl spawn "$device" defaults write $app noop.account.testServer "http://127.0.0.1:$port"
# More tab: keep the App group expanded so `ouvrir-compte.yml` reaches "Mon compte" without hunting headers.
xcrun simctl spawn "$device" defaults write $app more.expandedSections 'Insights,Body,Data,App'
# Six primary tabs overflow on iPhone: the ellipses tab becomes a tab list (Coach, …) instead of the
# More index. Match a typical phone tab bar so `ouvrir-compte.yml` reaches Mon compte.
xcrun simctl spawn "$device" defaults write $app noop.coachEnabled -bool YES
[ -z "${DARK:-}" ] || xcrun simctl ui "$device" appearance dark
for flow in Tests-E2E/accounts/*.yaml; do
    name=$(basename "$flow" .yaml)
    if maestro --device "$device" test --test-output-dir "$out/$name" -e CODE="$code" "$flow" >"$out/$name.log" 2>&1; then
        echo "ok      $name"
    else
        echo "FAILED  $name: $(grep -m1 FAILED "$out/$name.log")"; exit 1
    fi
done
