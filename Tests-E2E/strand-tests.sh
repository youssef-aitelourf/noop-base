#!/bin/bash
# Runs StrandTests from a copy outside Documents, where macOS would block them.
#   Tests-E2E/strand-tests.sh                              every test
#   Tests-E2E/strand-tests.sh NutritionCoachLocalizationTests   one class
# In English: many of NOOP's tests compare English texts and fail on a French Mac.
# The copy has the changed files too, but nothing that Git ignores.
set -eu
cd "$(dirname "$0")/.."
copy=$HOME/Library/Caches/noop-strand-tests
mkdir -p "$copy/out"
# This folder is only ours: a file deleted from the repository must not stay in the copy. The build does.
find "$copy" -mindepth 1 -maxdepth 1 ! -name out -exec rm -rf {} +
git ls-files -z -c -o --exclude-standard | while IFS= read -r -d "" file; do [ ! -e "$file" ] || printf "%s\0" "$file"; done | rsync -a --from0 --files-from=- ./ "$copy/"
cp Config/BundleIdSecrets.example.xcconfig "$copy/Config/BundleIdSecrets.xcconfig"
cd "$copy"
# In the copy only, the app hosting the tests does not open Bluetooth: macOS would ask for it after each build.
perl -0pi -e 's/CB(?:Central|Peripheral)Manager\(delegate: self\b[^()]*\)/nil/g' Strand/BLE/*.swift
if grep -rnE "CB(Central|Peripheral)Manager\(" Strand StrandTests --include='*.swift' | grep -vE ":[0-9]+: *//"; then
    echo "These lines would open Bluetooth during the tests."; exit 1
fi
xcodegen -q
code=0
lockf -k -t 900 /tmp/noop-xcodebuild.lock xcodebuild test -project Strand.xcodeproj -scheme Strand -destination "platform=macOS" \
    -derivedDataPath out/DD -onlyUsePackageVersionsFromResolvedFile -testLanguage en -testRegion US ${1:+-only-testing:StrandTests/$1} \
    CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO >out/test.log 2>&1 || code=$?
grep -E "\.swift:[0-9]+(:[0-9]+)?: error: " out/test.log | sort -u || true
grep -E "Executed .* tests" out/test.log | tail -1 || true
echo "Log: $copy/out/test.log"
exit $code
