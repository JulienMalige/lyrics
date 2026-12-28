#!/bin/bash
# Regenerates DriveVerse.xcodeproj from project.yml, with the XcodeGen that is installed or else a pinned one: its
# authors' own release, which runs on both kinds of Mac. Homebrew has none prebuilt for Intel Macs any more and spends
# five to ten minutes compiling it.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=2.49.1
SHA256=85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b

if ! command -v xcodegen > /dev/null; then
    DIR="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/xcodegen-$VERSION"
    if [ ! -x "$DIR/xcodegen/bin/xcodegen" ]; then
        mkdir -p "$DIR"
        curl -fsSL --retry 3 -o "$DIR/xcodegen.zip" \
            "https://github.com/yonaskolb/XcodeGen/releases/download/$VERSION/xcodegen.zip"
        echo "$SHA256  $DIR/xcodegen.zip" | shasum -a 256 -c -
        unzip -q "$DIR/xcodegen.zip" -d "$DIR"
    fi
    PATH="$DIR/xcodegen/bin:$PATH"
fi
xcodegen generate
