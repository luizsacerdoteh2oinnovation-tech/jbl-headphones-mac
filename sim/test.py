"""Testa o app do DMG num Mac simulado (ver FakeBluetooth.m). Uso: python3 sim/test.py "caminho/JBL Headphones.app" [x86_64]"""
import json, os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
here = os.path.dirname(os.path.abspath(__file__)); app = sys.argv[1]; arch = sys.argv[2] if len(sys.argv) > 2 else 'arm64'
binary, lib = os.path.join(app, 'Contents/MacOS/JBLHeadphones'), os.path.join(tempfile.gettempdir(), f'fake-{arch}.dylib')
subprocess.run(['clang', '-arch', arch, '-dynamiclib', '-fobjc-arc', '-Wno-everything', '-framework', 'Foundation', '-framework', 'IOBluetooth', '-framework', 'CoreBluetooth',
                os.path.join(here, 'FakeBluetooth.m'), '-o', lib], check=True)
KEYS = dict(n='Cancelamento de ruído', a='Ambiente', t='Talk-through', p='Transparência', d='Automático', o='Desligado')
row = re.compile(r'PhoneModel\(brand: "([^"]+)", category: "[^"]+", name: "([^"]+)", img: "[^"]+", featured: \w+, proto: "([^"]+)", pids: "([^"]*)", modes: "([^"]*)", btName: "([^"]+)"\)')
MODELS = row.findall(open(os.path.join(here, '../Sources/JBLHeadphones/Catalog.swift'), encoding='utf-8').read())
assert len(MODELS) == 63
full = lambda b, n: ('JBL ' if b.startswith('JBL') else 'Haylou ' if b == 'Haylou' else '') + n
MINE, OTHER = '50:1B:6A:CF:75:7E', 'AA:AA:AA:AA:AA:AA'

def run(phones, *args):
    """Roda o app com estes fones por perto; devolve o que ele imprimiu e os comandos que cada fone recebeu."""
    fd, log = tempfile.mkstemp(); os.close(fd)
    env = dict(os.environ, SIM=json.dumps(phones), SIM_LOG=log, DYLD_INSERT_LIBRARIES=lib)
    try: r = subprocess.run(['arch', '-' + arch, '-e', 'DYLD_INSERT_LIBRARIES=' + lib, binary, '--diag', *args], env=env, capture_output=True, text=True, timeout=90)
    except subprocess.TimeoutExpired as e: return f'TRAVOU {e.stdout}', {}
    got = {}
    for l in open(log): a, h = l.split(); got.setdefault(a, []).append(h)
    os.remove(log)
    return r.stdout + r.stderr[-400:] + ('' if r.returncode in (0, 1) else f'\nCÓDIGO {r.returncode}'), got

def model(m, name=None, chip=None):
    b, n, proto, pids, modes, bt = m
    p = dict(name=name or bt, address=MINE, proto=proto, paired=True, connected=True)
    if b.startswith('JBL'): p.update(vid=0x0ECB, pid=int(pids.split(',')[0], 16))
    if chip: p['chip'] = chip
    return p

def every(m, chip=None):
    """O app acha o fone sozinho e passa por todos os modos."""
    out, got = run([model(m, chip=chip)], '--modos'); want = full(m[0], m[1])
    ok = f'detectado: {want}\n' in out and 'CÓDIGO' not in out
    if m[4]: ok = ok and 'modo atual: Desligado' in out and all(f'trocar para {KEYS[c]}: {KEYS[c]}\n' in out for c in m[4])
    else: ok = ok and 'O booster funciona nele' in out and not got
    return f'{want} {chip or ""}'.strip(), ok, out

def case(title, phones, *checks, args=('--modos',)):
    out, got = run(phones, *args); return title, all(c(out, got) for c in checks), out + json.dumps(got)

by = {m[1]: m for m in MODELS}
wave, s40 = model(by['Wave Buds 2'], 'Fone do Luiz'), dict(name='Fone do Luiz', address=MINE, proto='haylou', paired=True, connected=True)
neighbour = dict(name='JBL Wave Buds 2', address=OTHER, proto='jbl', rssi=-20)
says = lambda s: lambda out, got: s in out
only_question = lambda out, got: set(got.get(OTHER, [])) <= {'AA1100'}
silent = lambda out, got: not got.get(OTHER)
jobs = [lambda m=m, c=c: every(m, c) for m in MODELS for c in (('AB1552', 'AB1562E', 'AB1568') if m[2] == 'airoha' else (None,))]
jobs += [lambda a=a, k=k: case(a, *k) for a, *k in [
    ('Wave Buds 2 renomeado, com o do vizinho mais perto', [neighbour, dict(wave, adv='JBL Wave Buds 2-LE', rssi=-70)], says('detectado: JBL Wave Buds 2'), says('trocar para Ambiente: Ambiente'), only_question),
    ('só o fone do vizinho por perto, o meu pareado e desligado', [neighbour, dict(wave, proto='', connected=False)], says('outras pessoas'), only_question),
    ('fone que não diz quem é', [dict(wave, mute=True, adv='JBL Wave Buds 2-LE')], says('não confirmou a identidade')),
    ('nenhum fone pareado, o do vizinho por perto', [neighbour], says('detectado: nenhum'), silent),
    ('Haylou renomeado', [s40], says('detectado: Haylou S40'), says('trocar para Automático: Automático')),
    ('Haylou renomeado que o Mac ainda não consultou', [dict(s40, hidden=True)], says('detectado: Haylou S40'), says('trocar para Transparência: Transparência')),
    ('Galaxy Buds renomeado', [dict(name='Buds da Bia', address=MINE, proto='samsung', paired=True, connected=True)], says('detectado: Galaxy Buds3'), says('trocar para Ambiente: Ambiente')),
    ('dois fones pareados: usa o conectado', [model(by['Tour Pro 2']) | dict(connected=False, address=OTHER), model(by['S30'])], says('detectado: Haylou S30'), silent),
    ('outros aparelhos pareados', [dict(name='Magic Mouse', address=MINE, proto='', paired=True, connected=True, vid=0x4C, pid=0x269)], says('fora do catálogo'), says('detectado: nenhum')),
]]
with ThreadPoolExecutor(12) as pool: results = list(pool.map(lambda j: j(), jobs))
bad = [r for r in results if not r[1]]
for t, _, out in bad: print(f'FALHOU: {t}\n{out}\n')
print(f'{arch}: {len(results) - len(bad)} de {len(results)} cenários certos')
for t, ok, _ in results[-9:]: print(('  ok      ' if ok else '  FALHOU  ') + t)
sys.exit(bool(bad))
