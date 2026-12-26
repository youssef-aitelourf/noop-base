#!/bin/bash
# Prepares a Grok cloud Mac: tools, build identifier and food database. Safe to run again.
# Paste it in the environment's "Install script". REPOS is the folder that holds noop-base and noop-whoop.
set -eu
repos=${REPOS:-/agent/repos}
export HOMEBREW_NO_INSTALL_UPGRADE=1 HOMEBREW_NO_INSTALL_CLEANUP=1
command -v xcodegen >/dev/null || brew install xcodegen
command -v uv >/dev/null || brew install uv
command -v maestro >/dev/null || brew install mobile-dev-inc/tap/maestro
[ -d /opt/homebrew/opt/openjdk@17 ] || brew install openjdk@17

# The trial version's identifier, which the tests expect. NOOP_SERVER is an optional secret of the environment.
{
    echo "BUNDLE_ID_PREFIX = com.youssefaitelourf.essai"
    echo "NOOP_SERVER = ${NOOP_SERVER:-}"
} > "$repos/noop-base/Config/BundleIdSecrets.xcconfig"

# The food database, from its public sources (Ciqual on Zenodo, Open Food Facts on Hugging Face).
cd "$repos/noop-whoop/server"
if [ ! -s build/foods.db ]; then
    mkdir -p build/ciqual2025
    for name in alim alim_grp compo const; do
        file=${name}_2025_11_03.xml
        [ -s "build/ciqual2025/$file" ] || {
            curl -fsSL --retry 3 -o "build/ciqual2025/$file.part" \
                "https://zenodo.org/api/records/17550133/files/$file/content"
            mv "build/ciqual2025/$file.part" "build/ciqual2025/$file"
        }
    done
    uv run --no-project --python 3.12 --with-requirements requirements-dev.txt \
        python -m scripts.build_foods --ciqual build/ciqual2025 --off-cache build/off-fr.parquet ||
        echo "The food database was not built. Run this script again before testing the food search."
fi
