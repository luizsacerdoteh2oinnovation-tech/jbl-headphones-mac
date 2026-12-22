import Foundation

/// key = texto que o app mostra como modo atual; label = texto do botão.
struct Mode: Identifiable {
    let code: Character
    let key, label: String
    var id: String { key }

    static let all = [
        Mode(code: "n", key: "Cancelamento de ruído", label: "Cancelar ruído"), Mode(code: "a", key: "Ambiente", label: "Ambiente"),
        Mode(code: "t", key: "Talk-through", label: "Talk-through"), Mode(code: "p", key: "Transparência", label: "Transparência"),
        Mode(code: "d", key: "Automático", label: "Automático"), Mode(code: "o", key: "Desligado", label: "Desligado"),
    ]
}

/// Um fone do catálogo: acha o par dele neste Mac, abre o canal e troca o modo de ruído.
final class Headphone: ObservableObject {
    let model: PhoneModel
    let modes: [Mode]
    var address: UInt64?                    // escolhido pela detecção automática (nil = qualquer um deste modelo pareado aqui)

    @Published var current: String?         // key do modo confirmado pelo fone
    @Published var status = "Desconectado"
    @Published var busy = false

    private var link: Link?
    private var proto = Proto()

    init(_ model: PhoneModel) {
        self.model = model
        modes = model.modes.map { c in Mode.all.first { $0.code == c }! }
    }

    /// Aplica o modo `key` (nil = só consulta o modo atual).
    func apply(_ key: String?) {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            let result = await run(key)
            let ok = modes.contains { $0.key == result }
            current = ok ? result : nil
            status = ok ? "Pronto." : result
            busy = false
        }
    }

    func close() {
        link?.close()
        link = nil
        current = nil
    }

    /// Devolve a key do modo atual; qualquer outro texto é uma mensagem para o usuário.
    @MainActor func run(_ key: String?) async -> String {
        if modes.isEmpty { return "Este fone não tem modos de ruído para trocar. O booster funciona nele normalmente." }
        var last = ""
        for _ in 0..<2 {
            do {
                if link?.alive != true {
                    close()
                    // Trava de segurança: sem este modelo pareado aqui, nada é procurado nem enviado.
                    let mine = Paired.list().filter { $0.model?.id == model.id }
                    guard let me = mine.first(where: { $0.address == address }) ?? mine.first(where: { $0.connected }) ?? mine.first else {
                        return "Nenhum \(model.fullName) pareado com este Mac. Pareie o seu fone em Ajustes do Sistema > Bluetooth. Por segurança, o app só controla fones pareados aqui."
                    }
                    proto = Proto.make(model.proto)
                    let opened = try await Link.open(me, model, proto) { self.status = $0 }
                    link = opened
                    if let hello = proto.hello {
                        try opened.write(hello)
                        guard await wait(4000, until: { self.proto.ready }) else { throw Fail("O fone não respondeu.") }
                    }
                }
                guard let link = link else { continue }
                proto.clear()
                if let mode = modes.first(where: { $0.key == key }) {
                    status = "Enviando comando..."
                    for frame in proto.set(mode.code) { try link.write(frame) }
                    _ = await wait(800) { self.proto.error != nil }  // o fone leva um instante para trocar
                    if let refused = proto.error { return refused }
                    proto.clear()
                }
                status = "Confirmando o modo..."
                try link.write(proto.query)
                guard await wait(4000, until: { self.proto.state != nil || self.proto.error != nil }) else { throw Fail("O fone não respondeu.") }
                return proto.error ?? modes.first { $0.code == proto.state }?.key ?? "O fone está em um modo que este app não conhece."
            } catch {
                last = (error as? Fail)?.message ?? "Erro: \(error.localizedDescription)"
                close()
            }
        }
        return last
    }
}
