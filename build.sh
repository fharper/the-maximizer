#!/usr/bin/env zsh
# Builds "The Maximizer.app" into the build folder next to this script.
set -euo pipefail
cd "${0:A:h}" || exit 1

APP="build/The Maximizer.app"
# Signs with the first codesigning identity in the keychain, or ad-hoc when there is none.
# The same identity each time keeps the Accessibility permission across rebuilds.
sign_id="$(security find-identity -v -p codesigning | sed -n 's/.*"\(.*\)"/\1/p' | head -1)"

rm -rf "${APP:?}"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

if [[ ! -f AppIcon.icns ]]; then
    swift make-icon.swift
    iconutil -c icns AppIcon.iconset -o AppIcon.icns
    rm -r AppIcon.iconset
fi

# Without -target, the app only runs on the macOS that built it, or later
swiftc -O -target "$(uname -m)-apple-macos13.0" -o "$APP/Contents/MacOS/TheMaximizer" Sources/*.swift
cp Info.plist "$APP/Contents/"
cp AppIcon.icns "$APP/Contents/Resources/"
codesign --force --sign "${sign_id:--}" "$APP"

print -r -- "Built $PWD/$APP"
