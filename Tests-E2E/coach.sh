#!/bin/sh
# Coach tab + settings Maestro flows (local noop-whoop server, no external LLM required for navigation tests).
set -eu
cd "$(dirname "$0")/.."
app=com.youssefaitelourf.essai.noop
port=8769
server_dir=${NOOP_SERVER_DIR:?the server/ folder of noop-whoop}
password=coach-e2e-test
email=coach@example.com
email_b=coach-b@example.com
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true
device=$(cat build/e2e-device)
out=$PWD/build/e2e-coach
rm -rf "$out"; mkdir -p "$out"
server_pid=
finish() {
    [ -z "$server_pid" ] || kill "$server_pid" 2>/dev/null || true
    [ -n "${KEEP:-}" ] || xcrun simctl shutdown "$device" 2>/dev/null || true
}
trap finish EXIT
trap 'exit 1' INT TERM

export DATABASE_PATH="$out/server.db" BACKUPS_DIR="$out/backups" FOODS_PATH="${FOODS_PATH:-$out/none.db}"
python="uv run -q --no-project --python 3.12 --with-requirements requirements.txt"
(
    cd "$server_dir"
    for addr in "$email" "$email_b"; do
        printf '%s\n' "$password" | $python python -m app.admin create-user --email "$addr"
    done
    exec env OPENROUTER_API_KEY="${OPENROUTER_API_KEY:-}" \
        $python uvicorn app.main:create_app --factory --host 127.0.0.1 --port $port
) >"$out/server.log" 2>&1 &
server_pid=$!
xcrun simctl bootstatus "$device" -b >/dev/null
for _ in $(seq 90); do curl -s "http://127.0.0.1:$port/health" >/dev/null && break; sleep 0.5; done

xcrun simctl uninstall "$device" $app 2>/dev/null || true
xcrun simctl install "$device" "build/DD/Build/Products/Debug-iphonesimulator/NOOP Staging.app"
xcrun simctl spawn "$device" defaults delete $app 2>/dev/null || true
xcrun simctl spawn "$device" defaults write $app noop.onboarded -bool YES
xcrun simctl spawn "$device" defaults write $app noop.acceptedTermsVersion 2.0
xcrun simctl spawn "$device" defaults write $app noop.lastSeenChangelogVersion 12.0.0
xcrun simctl spawn "$device" defaults write $app noop.account.testServer "http://127.0.0.1:$port"
xcrun simctl spawn "$device" defaults write $app noop.account.asked -bool YES
xcrun simctl spawn "$device" defaults write $app noop.coachEnabled -bool YES
xcrun simctl spawn "$device" defaults write $app more.expandedSections 'Insights,Body,Data,App'

common="-e EMAIL=$email -e PASSWORD=$password -e EMAIL_B=$email_b -e SERVER=http://127.0.0.1:$port"
for flow in Tests-E2E/coach/*.yaml; do
    case "$(basename "$flow")" in _launch.yaml|open-coach.yaml|connect.yml) continue ;; esac
    name=$(basename "$flow" .yaml)
    if maestro --device "$device" test --test-output-dir "$out/$name" $common "$flow" >"$out/$name.log" 2>&1; then
        echo "ok      $name"
    else
        echo "FAILED  $name"
        tail -40 "$out/$name.log"
        exit 1
    fi
done