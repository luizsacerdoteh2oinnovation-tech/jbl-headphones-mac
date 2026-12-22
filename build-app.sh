#!/bin/bash
# Compila e monta "Concha.app" nesta pasta. Precisa do Xcode ou das Command Line Tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
BIN="$(swift build -c release --show-bin-path)"

APP="Concha.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/JBLHeadphones" "$APP/Contents/MacOS/Concha"
cp Info.plist "$APP/Contents/Info.plist"
cp -R img "$APP/Contents/Resources/img"
cp Concha.icns "$APP/Contents/Resources/"
# Assinatura "ad-hoc": o macOS exige alguma assinatura para liberar o Bluetooth.
codesign --force --deep --sign - "$APP"

echo "Pronto: $(pwd)/$APP  (abra com: open \"$APP\")"
