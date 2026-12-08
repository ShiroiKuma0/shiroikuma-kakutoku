#!/usr/bin/env bash
# Build the signed release APK of shiroikuma-kakutoku (白い熊 獲得, Obtainium fork),
# copy it to ~/tmp/shiroikuma-kakutoku_<VERSION_NAME>+<BUILD_NUMBER, 3 digits>_arm64-v8a.apk,
# then raise BUILD_NUMBER and FORK_VERSION_CODE in fork.properties.
#
# (Upstream's own build.sh is untouched — it drives their multi-flavor release
# pipeline; this script is the fork's build entry point.)
#
# Versioning: fork.properties drives android/app/build.gradle.kts —
#   versionName = "<VERSION_NAME>+<BUILD_NUMBER, zero-padded to 3 digits>"
#   versionCode = FORK_VERSION_CODE (a plain number, one higher with every build)
# A new upstream version in pubspec.yaml restarts the counter at +000.
set -euo pipefail
cd "$(dirname "$0")"

export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
export ANDROID_HOME=/home/shiroikuma/android-sdk
FLUTTER=/home/shiroikuma/flutter/bin/flutter
BUILD_TOOLS=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
# The release certificate (CN=shiroikuma-kakutoku) — a public fingerprint, not a secret.
RELEASE_CERT=5d0f1d5db083c648f89e82dae1dfd28675f7be6277e2a2039f62e509cbecd175

prop() { grep "^$1=" fork.properties | cut -d= -f2 | tr -d '[:space:]'; }
setprop() { sed -i "s/^$1=.*/$1=$2/" fork.properties; }
die() { printf '\033[31m!!! %s\033[0m\n' "$*" >&2; exit 1; }

# A new upstream version (pubspec.yaml "version: <name>+<code>") restarts the counter.
UPSTREAM_NAME=$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' pubspec.yaml)
[ -n "$UPSTREAM_NAME" ] || die "no version in pubspec.yaml"
if [ "$UPSTREAM_NAME" != "$(prop VERSION_NAME)" ]; then
    printf '\033[36m>>> new upstream version %s: counter restarts at +000\033[0m\n' "$UPSTREAM_NAME"
    setprop VERSION_NAME "$UPSTREAM_NAME"
    setprop BUILD_NUMBER 0
fi

VERSION_NAME=$(prop VERSION_NAME)
BUILD_NUMBER=$(prop BUILD_NUMBER)
VERSION_CODE=$(prop FORK_VERSION_CODE)
[ -n "$VERSION_CODE" ] || die "fork.properties: FORK_VERSION_CODE is missing"
BUILD_NUMBER_PADDED=$(printf '%03d' "$BUILD_NUMBER")
APK="$HOME/tmp/shiroikuma-kakutoku_${VERSION_NAME}+${BUILD_NUMBER_PADDED}_arm64-v8a.apk"
# Never overwrite an older build.
[ ! -e "$APK" ] || die "$APK exists already — raise BUILD_NUMBER instead of overwriting it"

"$FLUTTER" build apk --release --flavor normal \
    --target-platform android-arm64 \
    --dart-define=APP_VERSION="$VERSION_NAME"

OUT=build/app/outputs/flutter-apk/app-normal-release.apk
# Only a release-signed APK leaves the build directory: no unsigned, no debug-signed one.
# (Each tool's whole output is read first: a "| head -1" would break its pipe, and pipefail
# would end the script without a word.)
CERTS=$("$BUILD_TOOLS"/apksigner verify --print-certs "$OUT" 2>/dev/null) || CERTS=
CERT=$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p;s/^V2 Signer: certificate SHA-256 digest: //p' \
    <<<"$CERTS" | sed -n 1p)
[ "$CERT" = "$RELEASE_CERT" ] ||
    die "$OUT is not signed with the release key (got '${CERT:-no signature}') — check android/key.properties"
BADGING=$("$BUILD_TOOLS"/aapt2 dump badging "$OUT")
BADGING=${BADGING%%$'\n'*}
case "$BADGING" in
    *"name='shiroikuma.kakutoku' versionCode='$VERSION_CODE' versionName='$VERSION_NAME+$BUILD_NUMBER_PADDED'"*) ;;
    *) die "unexpected badging: $BADGING" ;;
esac
cp -n "$OUT" "$APK"

setprop BUILD_NUMBER $((BUILD_NUMBER + 1))
setprop FORK_VERSION_CODE $((VERSION_CODE + 1))

printf '\033[36m>>> %s\033[0m\n' "$APK"
printf '\033[36m>>> versionCode %s\033[0m\n' "$VERSION_CODE"
