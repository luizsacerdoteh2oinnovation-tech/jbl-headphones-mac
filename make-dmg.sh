#!/bin/bash
# Uso: ./make-dmg.sh arm64   (Mac com chip Apple)   ou   ./make-dmg.sh x86_64   (Mac Intel)
# Gera dist/JBL-Headphones-<arch>.dmg com o app dentro e um atalho para a pasta Aplicativos.
set -euo pipefail
cd "$(dirname "$0")"
ARCH="${1:?informe arm64 ou x86_64}"

swift build -c release --arch "$ARCH"
BIN="$(swift build -c release --arch "$ARCH" --show-bin-path)"

OUT="dist/$ARCH"
APP="$OUT/stage/JBL Headphones.app"
rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/JBLHeadphones" "$APP/Contents/MacOS/JBLHeadphones"
cp Info.plist "$APP/Contents/Info.plist"
cp -R img "$APP/Contents/Resources/img"
# Assinatura "ad-hoc" (sem conta Apple): o macOS exige alguma assinatura para liberar o Bluetooth.
codesign --force --deep --sign - "$APP"
ln -s /Applications "$OUT/stage/Applications"

hdiutil create -volname "JBL Headphones" -srcfolder "$OUT/stage" -ov -format UDZO "dist/JBL-Headphones-$ARCH.dmg"
echo "Pronto: dist/JBL-Headphones-$ARCH.dmg"
