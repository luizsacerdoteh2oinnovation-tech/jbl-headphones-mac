import Foundation

struct Fail: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

/// Um fone controlável. As telas só conhecem esta classe; cada modelo implementa `apply` e `close`.
class Device: NSObject, ObservableObject {
    let name: String
    let image: String
    let modes: [Mode]

    @Published var current: String?      // key do modo confirmado pelo fone
    @Published var status = "Desconectado"
    @Published var busy = false

    init(name: String, image: String, modes: [Mode]) {
        self.name = name
        self.image = image
        self.modes = modes
        super.init()
    }

    /// Aplica o modo `key` (nil = só consulta o modo atual).
    func apply(_ key: String?) {}
    func close() {}

    /// Encerra uma operação: `result` é a key do modo atual ou uma mensagem de erro.
    func finish(_ result: String) {
        let ok = modes.contains { $0.key == result }
        current = ok ? result : nil
        status = ok ? "Pronto." : result
        busy = false
    }
}
