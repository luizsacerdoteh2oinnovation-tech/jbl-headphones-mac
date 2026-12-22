#!/bin/bash
# Mede o booster com som de verdade num Mac sem caixa de som: um tom passa por uma saída virtual (BlackHole) e é gravado de volta.
# Só para a máquina de testes do GitHub: instala a saída virtual e libera a captura de áudio sem perguntar.
set -u
APP="$1"; T="$(mktemp -d)"
brew install --quiet --cask blackhole-2ch >/dev/null 2>&1; brew install --quiet switchaudio-osx ffmpeg >/dev/null 2>&1
sudo launchctl kickstart -kp system/com.apple.audio.coreaudiod; sleep 3
SwitchAudioSource -t output -s "BlackHole 2ch"; SwitchAudioSource -t input -s "BlackHole 2ch"
for DB in "$HOME/Library/Application Support/com.apple.TCC/TCC.db" "/Library/Application Support/com.apple.TCC/TCC.db"; do
  sudo sqlite3 "$DB" "CREATE TEMP TABLE t AS SELECT * FROM access WHERE service='kTCCServiceMicrophone'; UPDATE t SET service='kTCCServiceAudioCapture'; INSERT OR REPLACE INTO access SELECT * FROM t;" 2>&1 | head -2
done
python3 - "$T/tom.wav" <<'PY'
import math, struct, sys, wave
w = wave.open(sys.argv[1], 'wb'); w.setparams((2, 2, 48000, 0, 'NONE', ''))
w.writeframes(b''.join(struct.pack('<hh', *[int(3277 * math.sin(2 * math.pi * 440 * i / 48000))] * 2) for i in range(48000 * 40))); w.close()
PY
level() { ffmpeg -hide_banner -f avfoundation -i ":BlackHole 2ch" -t 2 -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(.*\) dB/\1/p'; }
afplay "$T/tom.wav" & sleep 2
BEFORE="$(level)"
"$APP/Contents/MacOS/Concha" --booster & P=$!; sleep 3
DURING="$(level)"; kill -0 $P || echo "booster: desligou antes da medida"; wait $P; R=$?; sleep 1
AFTER="$(level)"; kill %1 2>/dev/null
echo "booster: antes ${BEFORE} dB, ligado ${DURING} dB, depois ${AFTER} dB (código $R)"
python3 -c "b,d,a=map(float,('$BEFORE','$DURING','$AFTER')); ok=abs(d-b-6)<0.7 and abs(a-b)<0.7; print('booster: ganho de %.1f dB, %s' % (d-b, 'certo' if ok else 'ERRADO')); exit(not ok)"
