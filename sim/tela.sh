#!/bin/bash
# Abre a janela do app com um Haylou S40 renomeado (simulado), troca o modo pelo botão e fotografa a tela.
APP="$1"; OUT="$2"; export SIM_LOG="$(mktemp)" LC_ALL=en_US.UTF-8 # sem UTF-8 o osascript perde os acentos
export SIM='[{"name":"Fone do Luiz","address":"50:1B:6A:CF:75:7E","proto":"haylou","paired":true,"connected":true},{"name":"JBL Wave Buds 2","address":"AA:AA:AA:AA:AA:AA","proto":"jbl","rssi":-20}]'
DYLD_INSERT_LIBRARIES="$TMPDIR/fake-arm64.dylib" "$APP/Contents/MacOS/Concha" & P=$!
sleep 7; screencapture -x "$OUT/tela-1-detectado.png"
osascript -e 'tell application "System Events" to tell (first process whose unix id is '$P')
  set frontmost to true
  repeat with e in (entire contents of window 1)
    try
      if (role of e is "AXButton") and ((name of e is "Transparência") or (description of e is "Transparência") or (title of e is "Transparência")) then
        click e
        return "cliquei em Transparência"
      end if
    end try
  end repeat
  click at {278, 446} -- onde o botão aparece na foto
  return "botão não achado pelo nome, cliquei na posição dele"
end tell'
sleep 4; screencapture -x "$OUT/tela-2-transparencia.png"; kill $P
echo "tela: comandos recebidos: $(cut -d' ' -f2 "$SIM_LOG" | tr '\n' ' ')"
grep -q "020402DDEEFF" "$SIM_LOG" && echo "tela: o botão trocou o modo do fone" || { echo "tela: FALHOU"; exit 1; }
