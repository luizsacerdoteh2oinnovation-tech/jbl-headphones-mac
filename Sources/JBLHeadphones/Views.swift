import AppKit
import SwiftUI

enum Theme {
    static let bg = Color(red: 14 / 255, green: 14 / 255, blue: 16 / 255)
    static let panel = Color(red: 23 / 255, green: 23 / 255, blue: 26 / 255)
    static let card = Color(red: 30 / 255, green: 30 / 255, blue: 35 / 255)
    static let hover = Color(red: 42 / 255, green: 42 / 255, blue: 49 / 255)
    static let border = Color(red: 48 / 255, green: 48 / 255, blue: 56 / 255)
    static let muted = Color(red: 142 / 255, green: 142 / 255, blue: 152 / 255)
    static let accent = Color(red: 255 / 255, green: 106 / 255, blue: 19 / 255)
    static let featured = Color(red: 45 / 255, green: 212 / 255, blue: 191 / 255)
}

// As fotos ficam em JBL Headphones.app/Contents/Resources/img (copiadas pelo build-app.sh).
enum Photos {
    private static var cache: [String: NSImage] = [:]
    static func image(_ key: String) -> NSImage? {
        if let hit = cache[key] { return hit }
        guard let url = Bundle.main.url(forResource: key, withExtension: "png", subdirectory: "img"),
              let img = NSImage(contentsOf: url) else { return nil }
        cache[key] = img
        return img
    }
}

/// Fones com controle (chave "Marca/Modelo" do catálogo) e o que está em uso.
final class Hub: ObservableObject {
    let devices: [String: Device]
    @Published var active: Device
    @Published var detected = ""          // "Detectado: <nome no Bluetooth>"

    init() {
        let wave = WaveBuds2()
        devices = [
            "JBL/Wave Buds 2": wave,
            "Haylou/S40": Haylou(name: "Haylou S40", image: "haylou_s40", model: "S40", wires: [1, 2, 4, 0]),
            "Haylou/S30": Haylou(name: "Haylou S30", image: "haylou_s30", model: "S30", wires: [1, 2, 0]),
        ]
        active = wave
    }

    func select(_ key: String) {
        guard let d = devices[key], d !== active, !active.busy else { return }
        detected = ""
        active.close()
        active = d
        d.apply(nil)
    }

    /// Ao abrir: acha sozinho o fone compatível pareado com este Mac (Device ID ou serviço), com qualquer nome.
    func autoDetect() {
        let compatible = Paired.list().filter { $0.isWaveBuds2 || $0.isHaylou }
        guard let pick = compatible.first(where: { $0.connected }) ?? compatible.first else {
            active.status = "Nenhum fone compatível está pareado com este Mac. Pareie o seu fone em Ajustes do Sistema > Bluetooth e reabra o app."
            return
        }
        let key = pick.isWaveBuds2 ? "JBL/Wave Buds 2" : (pick.haylouModel == "S30" ? "Haylou/S30" : "Haylou/S40")
        guard let d = devices[key] else { return }
        if let h = d as? Haylou { h.address = pick.device.addressString }
        if d !== active { active.close(); active = d }
        detected = "Detectado: \"\(pick.name)\""
        d.apply(nil)
    }
}

struct ModeButtonStyle: ButtonStyle {
    let on: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(RoundedRectangle(cornerRadius: 12).fill(on ? Theme.accent : (configuration.isPressed ? Theme.hover : Theme.card)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Theme.accent : Theme.border, lineWidth: 1))
    }
}

struct ContentView: View {
    @StateObject private var hub = Hub()
    @State private var query = ""
    @State private var note = ""

    var body: some View {
        HStack(spacing: 0) {
            SidePanel(dev: hub.active, detected: hub.detected, note: $note).frame(width: 330)
            CatalogView(hub: hub, query: $query, note: $note)
        }
        .background(Theme.bg)
        .preferredColorScheme(.dark)
        .frame(minWidth: 940, minHeight: 640)
        .onAppear { hub.autoDetect() }
    }
}

struct SidePanel: View {
    @ObservedObject var dev: Device
    let detected: String
    @Binding var note: String
    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("FONE EM USO").font(.system(size: 11, weight: .bold)).tracking(1).foregroundColor(Theme.muted)
            Group {
                if let img = Photos.image(dev.image) {
                    Image(nsImage: img).resizable().scaledToFit()
                } else {
                    Color.clear
                }
            }
            .frame(maxWidth: .infinity).frame(height: 170).padding(.top, 14)
            Text(dev.name).font(.system(size: 22, weight: .bold)).padding(.top, 6)
            Text(dev.current.map { "● " + $0 } ?? "Sem modo confirmado")
                .font(.system(size: 13, weight: .bold)).foregroundColor(Theme.accent).padding(.top, 4)
            if !detected.isEmpty {
                Text(detected).font(.system(size: 11)).foregroundColor(Theme.muted).lineLimit(1).padding(.top, 2)
            }

            Text("RUÍDO").font(.system(size: 11, weight: .bold)).tracking(1).foregroundColor(Theme.muted).padding(.top, 22)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(dev.modes) { m in
                    Button(m.label) { note = ""; dev.apply(m.key) }
                        .buttonStyle(ModeButtonStyle(on: dev.current == m.key))
                        .disabled(dev.busy)
                }
            }
            .padding(.top, 10)

            Button("Atualizar / reconectar") { note = ""; dev.close(); dev.apply(nil) }
                .buttonStyle(ModeButtonStyle(on: false))
                .disabled(dev.busy)
                .padding(.top, 8)

            Text(note.isEmpty ? dev.status : note)
                .font(.system(size: 12)).foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 16)
            Spacer(minLength: 0)
            Text("Sem booster de volume na versão Mac.").font(.system(size: 11)).foregroundColor(Theme.muted)
        }
        .padding(28)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.panel)
    }
}

struct CatalogView: View {
    @ObservedObject var hub: Hub
    @Binding var query: String
    @Binding var note: String

    private func visible(_ m: Headphone) -> Bool { query.isEmpty || m.name.localizedCaseInsensitiveContains(query) }
    private func key(_ m: Headphone) -> String { "\(m.brand)/\(m.name)" }

    // Marca com destaque primeiro; as demais na ordem do catálogo.
    private var brands: [String] {
        var order: [String] = []
        for m in Catalog.all where !order.contains(m.brand) { order.append(m.brand) }
        let featured = order.filter { b in Catalog.all.contains { $0.brand == b && $0.featured } }
        return featured + order.filter { !featured.contains($0) }
    }

    private func categories(_ brand: String) -> [String] {
        var out: [String] = []
        for m in Catalog.all where m.brand == brand && visible(m) && !out.contains(m.category) { out.append(m.category) }
        return out
    }

    private func items(_ brand: String, _ category: String) -> [Headphone] {
        let list = Catalog.all.filter { $0.brand == brand && $0.category == category && visible($0) }
        return list.filter { $0.featured } + list.filter { !$0.featured }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Catálogo").font(.system(size: 26, weight: .bold))
                    Text("\(Catalog.all.count) modelos. Clique em um fone \"controlável\" para usá-lo.")
                        .font(.system(size: 12)).foregroundColor(Theme.muted)
                }
                Spacer()
                TextField("Buscar modelo...", text: $query)
                    .textFieldStyle(.plain).padding(10).frame(width: 260)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
            }
            .padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 8)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(brands, id: \.self) { brand in
                        section(brand, categories(brand))
                    }
                }
                .padding(.horizontal, 32).padding(.bottom, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func section(_ brand: String, _ cats: [String]) -> some View {
        if !cats.isEmpty {
            Text(brand).font(.system(size: 20, weight: .bold)).padding(.top, 26)
            ForEach(cats, id: \.self) { cat in
                let list = items(brand, cat)
                Text("\(cat.uppercased()) · \(list.count)")
                    .font(.system(size: 11, weight: .bold)).foregroundColor(Theme.muted)
                    .padding(.top, 14).padding(.bottom, 10)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 168, maximum: 168), spacing: 12, alignment: .top)],
                          alignment: .leading, spacing: 12) {
                    ForEach(list) { m in
                        let k = key(m)
                        let device = hub.devices[k]
                        CardView(model: m, supported: device != nil, selected: device != nil && device === hub.active) {
                            if device != nil {
                                note = ""
                                hub.select(k)
                            } else {
                                note = "\(m.name): só catálogo. Controle disponível para Wave Buds 2, Haylou S30 e Haylou S40."
                            }
                        }
                    }
                }
            }
        }
    }
}

struct CardView: View {
    let model: Headphone
    let supported: Bool
    let selected: Bool
    let onTap: () -> Void

    private var tag: String {
        if selected { return "EM USO" }
        if model.featured { return supported ? "DESTAQUE · CONTROLE" : "DESTAQUE" }
        return supported ? "CONTROLÁVEL" : ""
    }

    var body: some View {
        VStack(spacing: 8) {
            Group {
                if let img = Photos.image(model.img) {
                    Image(nsImage: img).resizable().scaledToFit()
                } else {
                    Color.clear
                }
            }
            .frame(height: 112)
            Text(model.name).font(.system(size: 14, weight: .bold)).lineLimit(1)
            if !tag.isEmpty {
                Text(tag).font(.system(size: 10, weight: .bold))
                    .foregroundColor(selected ? Theme.accent : (model.featured ? Theme.featured : Theme.muted))
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(width: 168, height: 184)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(selected ? Theme.accent : (model.featured ? Theme.featured : Theme.border), lineWidth: (selected || model.featured) ? 2 : 1))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture(perform: onTap)
    }
}
