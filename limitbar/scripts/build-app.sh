#!/bin/bash
# Xcode ve SwiftPM olmadan, doğrudan swiftc ile derler ve build/LimitBar.app paketini oluşturur.
# (Command Line Tools 27'de SwiftPM manifest'i link edilemiyor, o yüzden swiftc kullanıyoruz.)
set -euo pipefail
cd "$(dirname "$0")/.."

app="build/LimitBar.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

swiftc -O -parse-as-library -swift-version 5 \
  -target "$(uname -m)-apple-macosx14.0" \
  Sources/LimitBar/*.swift \
  -o "$app/Contents/MacOS/LimitBar"

cp Resources/Info.plist "$app/Contents/Info.plist"

# Ad-hoc imza ("-"): yerel çalıştırma ve SMAppService için yeterli,
# başka Mac'e dağıtım için Developer ID imzası gerekir.
codesign --force --sign - "$app"

echo "Hazır: $app"
