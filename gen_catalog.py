"""Gera Sources/JBLHeadphones/Catalog.swift e copia as fotos usadas, a partir de ../jbl-app/Catalog.cs (fonte única do catálogo)."""
import os, re, shutil
here = os.path.dirname(os.path.abspath(__file__)); app = os.path.join(here, '..', 'jbl-app')
rx = re.compile(r'^\s+new\("([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)", (true|false), "([^"]+)", "([^"]*)", "([^"]*)", "([^"]+)"\),$', re.M)
models = rx.findall(open(os.path.join(app, 'Catalog.cs'), encoding='utf-8').read())
assert len(models) == 63, len(models)
names = ('brand', 'category', 'name', 'img', 'featured', 'proto', 'pids', 'modes', 'btName')
rows = ',\n'.join('        PhoneModel(' + ', '.join(f'{k}: {v}' if k == 'featured' else f'{k}: "{v}"' for k, v in zip(names, m)) + ')' for m in models)
swift = f'''// Gerado por gen_catalog.py a partir de jbl-app/Catalog.cs. Não edite à mão.

/// proto: "jbl", "jblold", "jbl4" (Bluetooth LE); "airoha", "haylou", "samsung" (clássico). pids: códigos do Device ID.
/// modes: n ruído, a ambiente, t talk-through, p transparência, d automático, o desligado (vazio = sem modos de ruído).
struct PhoneModel: Identifiable {{
    let brand, category, name, img: String
    let featured: Bool
    let proto, pids, modes, btName: String
    var id: String {{ brand + "/" + name }}
    var fullName: String {{ brand.hasPrefix("JBL") ? "JBL " + name : brand == "Haylou" ? "Haylou " + name : name }}
}}

enum Catalog {{
    static let all: [PhoneModel] = [
{rows}
    ]
}}
'''
open(os.path.join(here, 'Sources', 'JBLHeadphones', 'Catalog.swift'), 'w', encoding='utf-8', newline='\n').write(swift)
for m in models: shutil.copy(os.path.join(app, 'img', m[3] + '.png'), os.path.join(here, 'img', m[3] + '.png'))
print(len(models), 'modelos')
