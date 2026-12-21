#!/bin/bash
# Compila e monta "JBL Headphones.app" nesta pasta. Precisa do Xcode ou das Command Line Tools (xcode-select --install).
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
BIN="$(swift build -c release --show-bin-path)"

APP="JBL Headphones.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/JBLHeadphones" "$APP/Contents/MacOS/JBLHeadphones"
cp Info.plist "$APP/Contents/Info.plist"
cp -R img "$APP/Contents/Resources/img"
# Assinatura "ad-hoc": o macOS exige alguma assinatura para liberar o Bluetooth.
codesign --force --deep --sign - "$APP"

echo "Autoteste do protocolo:"
"$APP/Contents/MacOS/JBLHeadphones" --selftest && echo "  ok" || { echo "  FALHOU"; exit 1; }
echo "Pronto: $(pwd)/$APP  (abra com: open \"$APP\")"
