#!/bin/sh
# Plays the flows in a simulator of their own, with made-up data. Build first: Tests-E2E/build.sh
#   Tests-E2E/run.sh            every flow
#   Tests-E2E/run.sh sante      the flows whose name contains one of these words
# KEEP=1 leaves the simulator on. Captures go to build/e2e, which is not in Git.
set -eu
cd "$(dirname "$0")/.."
app=com.youssefaitelourf.essai.noop
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true
device=$(cat build/e2e-device)
out=build/e2e
mkdir -p "$out"
[ -n "${KEEP:-}" ] || trap 'xcrun simctl shutdown "$device" 2>/dev/null || true' EXIT
xcrun simctl bootstatus "$device" -b >/dev/null
fresh() {
    xcrun simctl uninstall "$device" $app 2>/dev/null || true
    xcrun simctl install "$device" "build/DD/Build/Products/Debug-iphonesimulator/NOOP Staging.app"
    # The first screens are for the real owner to read and accept; tests start after them.
    xcrun simctl spawn "$device" defaults write $app noop.onboarded -bool YES
    xcrun simctl spawn "$device" defaults write $app noop.account.asked -bool YES
    xcrun simctl spawn "$device" defaults write $app noop.acceptedTermsVersion 2.0
    xcrun simctl spawn "$device" defaults write $app noop.lastSeenChangelogVersion 12.0.0
}
failed=
for flow in Tests-E2E/flows/*.yaml; do
    name=$(basename "$flow" .yaml)
    if [ $# -gt 0 ]; then
        wanted=
        for word in "$@"; do case "$name" in *"$word"*) wanted=1 ;; esac; done
        [ -n "$wanted" ] || continue
    fi
    case "$name" in 1-*|3-*) fresh ;; esac
    rm -rf "${out:?}/$name"
    if maestro --device "$device" test --test-output-dir "$out/$name" "$flow" >"$out/$name.log" 2>&1; then
        echo "ok      $name"
    else
        echo "FAILED  $name: $(grep -m1 FAILED "$out/$name.log")"; failed=1
    fi
done
[ -z "$failed" ]
