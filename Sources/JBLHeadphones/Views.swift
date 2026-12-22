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

// As fotos ficam em Concha.app/Contents/Resources/img (copiadas pelo build-app.sh).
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

/// Os fones do catálogo e o que está em uso.
final class Hub: ObservableObject {
    private let phones = Dictionary(uniqueKeysWithValues: Catalog.all.map { ($0.id, Headphone($0)) })
    @Published var active: Headphone
    @Published var detected = ""                    // "Detectado: <nome no Bluetooth>"
    @Published var paired: Set<String> = []         // modelos pareados com este Mac

    init() { active = phones["JBL/Wave Buds 2"]! }

    func select(_ id: String) {
        guard let d = phones[id], !active.busy else { return }
        detected = ""
        use(d)
    }

    private func use(_ d: Headphone) {
        if d !== active { active.close(); active = d }
        d.apply(nil)
    }

    /// Ao abrir: acha sozinho o fone do catálogo pareado com este Mac, com qualquer nome.
    @MainActor func autoDetect() async {
        let list = await Paired.refreshed()
        paired = Set(list.compactMap { $0.model?.id })
        guard let pick = Paired.pick(list), let model = pick.model, let d = phones[model.id] else {
            active.status = "Nenhum fone do catálogo está pareado com este Mac. Pareie o seu fone em Ajustes do Sistema > Bluetooth e reabra o app."
            return
        }
        d.address = pick.address
        detected = "Detectado: \"\(pick.name)\""
        use(d)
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
    @StateObject private var booster = Booster()
    @State private var query = ""

    var body: some View {
        HStack(spacing: 0) {
            SidePanel(dev: hub.active, detected: hub.detected, booster: booster).frame(width: 330)
            CatalogView(hub: hub, query: $query)
        }
        .background(Theme.bg)
        .preferredColorScheme(.dark)
        .frame(minWidth: 940, minHeight: 640)
        .task { await hub.autoDetect() }
    }
}

struct SidePanel: View {
    @ObservedObject var dev: Headphone
    let detected: String
    @ObservedObject var booster: Booster
    private let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                if let logo = Photos.image("logo") { Image(nsImage: logo).resizable().frame(width: 32, height: 32).accessibilityHidden(true) }
                Text("Concha").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
            }
            Group {
                if let img = Photos.image(dev.model.img) {
                    Image(nsImage: img).resizable().scaledToFit()
                } else {
                    Color.clear
                }
            }
            .frame(maxWidth: .infinity).frame(height: 170).padding(.top, 14)
            Text(dev.model.fullName).font(.system(size: 22, weight: .bold)).padding(.top, 6)
            Text(dev.current.map { "● " + $0 } ?? (dev.modes.isEmpty ? "Só booster" : "Sem modo confirmado"))
                .font(.system(size: 13, weight: .bold)).foregroundColor(Theme.accent).padding(.top, 4)
            if !detected.isEmpty {
                Text(detected).font(.system(size: 11)).foregroundColor(Theme.muted).lineLimit(1).padding(.top, 2)
            }

            Text("RUÍDO").font(.system(size: 11, weight: .bold)).tracking(1).foregroundColor(Theme.muted).padding(.top, 22)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(dev.modes) { m in
                    Button(m.label) { dev.apply(m.key) }
                        .buttonStyle(ModeButtonStyle(on: dev.current == m.key))
                        .disabled(dev.busy)
                }
            }
            .padding(.top, 10)

            Button("Atualizar / reconectar") { dev.close(); dev.apply(nil) }
                .buttonStyle(ModeButtonStyle(on: false))
                .disabled(dev.busy)
                .padding(.top, 8)

            HStack {
                Text("BOOSTER").font(.system(size: 11, weight: .bold)).tracking(1).foregroundColor(Theme.muted)
                Spacer()
                Text("+\(booster.db) dB").font(.system(size: 14, weight: .bold)).foregroundColor(Theme.accent)
            }
            .padding(.top, 20)
            Slider(value: Binding(get: { Double(booster.db) }, set: { if Int($0) != booster.db { booster.set(Int($0)) } }), in: 0...Double(Gain.max), step: 1)
                .tint(Theme.accent).accessibilityLabel("Booster em decibéis")
            Text(booster.status).font(.system(size: 11)).foregroundColor(Theme.muted).fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 12)
            Text(dev.status)
                .font(.system(size: 12)).foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(28)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.panel)
    }
}

struct CatalogView: View {
    @ObservedObject var hub: Hub
    @Binding var query: String

    private func visible(_ m: PhoneModel) -> Bool { query.isEmpty || m.name.localizedCaseInsensitiveContains(query) }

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

    private func items(_ brand: String, _ category: String) -> [PhoneModel] {
        let list = Catalog.all.filter { $0.brand == brand && $0.category == category && visible($0) }
        return list.filter { $0.featured } + list.filter { !$0.featured }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Catálogo").font(.system(size: 26, weight: .bold))
                    Text("\(Catalog.all.count) modelos. O seu fone é detectado ao abrir; clique em outro para trocar.")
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
                        CardView(model: m, paired: hub.paired.contains(m.id), selected: m.id == hub.active.model.id) { hub.select(m.id) }
                    }
                }
            }
        }
    }
}

struct CardView: View {
    let model: PhoneModel
    let paired: Bool
    let selected: Bool
    let onTap: () -> Void

    private var tag: String {
        if selected { return "EM USO" }
        return paired ? "PAREADO AQUI" : model.featured ? "DESTAQUE" : ""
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
