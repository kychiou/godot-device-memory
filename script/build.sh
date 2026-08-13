#!/usr/bin/env bash
# Builds the Android AARs and installs them into addon/bin/.
#
# Requires a godot-lib AAR for the compileOnly API surface:
#   GODOT_LIB_PATH=/abs/path/to/godot-lib.template_release.aar script/build.sh
# or drop a copy at android/libs/godot-lib.aar (gitignored) and run bare.
set -euo pipefail
cd "$(dirname "$0")/.."

GRADLE_ARGS=()
if [[ -n "${GODOT_LIB_PATH:-}" ]]; then
    GRADLE_ARGS+=("-PgodotLibPath=${GODOT_LIB_PATH}")
fi

./android/gradlew -p android assembleDebug assembleRelease "${GRADLE_ARGS[@]}"

mkdir -p addon/bin/debug addon/bin/release
cp android/build/outputs/aar/DeviceMemoryPlugin-debug.aar addon/bin/debug/
cp android/build/outputs/aar/DeviceMemoryPlugin-release.aar addon/bin/release/
echo "AARs installed into addon/bin/"
