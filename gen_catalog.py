"""Gera Sources/JBLHeadphones/Catalog.swift e copia as fotos usadas, a partir de ../jbl-app (fonte única do catálogo)."""
import os, re, shutil
here = os.path.dirname(os.path.abspath(__file__)); app = os.path.join(here, '..', 'jbl-app')
rx = re.compile(r'new\("([^"]+)", "([^"]+)", "([^"]+)", "([^"]*)"(?:, (true))?\)')
models = rx.findall(open(os.path.join(app, 'Catalog.cs'), encoding='utf-8').read())
assert models and all(m[3] for m in models)
rows = ',\n'.join(f'        Headphone(brand: "{b}", category: "{c}", name: "{n}", img: "{i}", featured: {"true" if f else "false"})' for b, c, n, i, f in models)
swift = ('// Gerado por gen_catalog.py a partir de jbl-app/Catalog.cs. Não edite à mão.\n\n'
         'struct Headphone: Identifiable {\n    let brand: String\n    let category: String\n    let name: String\n    let img: String\n    let featured: Bool\n'
         '    var id: String { brand + "/" + name }\n}\n\nenum Catalog {\n    static let all: [Headphone] = [\n' + rows + '\n    ]\n}\n')
open(os.path.join(here, 'Sources', 'JBLHeadphones', 'Catalog.swift'), 'w', encoding='utf-8', newline='\n').write(swift)
os.makedirs(os.path.join(here, 'img'), exist_ok=True)
for k in sorted({m[3] for m in models}): shutil.copy(os.path.join(app, 'img', k + '.png'), os.path.join(here, 'img', k + '.png'))
print(len(models), 'modelos')
