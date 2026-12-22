import Foundation

// Protocolos dos fones: só monta e lê bytes, sem Bluetooth. Igual a jbl-app/Protocols.cs, onde está a origem de cada formato.

let haylouChannel: [UInt8] = [0x00, 0x00, 0xFD, 0x3D, 0x00, 0x00, 0x10, 0x00, 0x80, 0x00, 0x00, 0x80, 0x5F, 0x9B, 0x34, 0xFB]
let samsungChannel: [UInt8] = [0x2E, 0x73, 0xA4, 0xAD, 0x33, 0x2D, 0x41, 0xFC, 0x90, 0xE2, 0x16, 0xBE, 0xF0, 0x65, 0x23, 0xF2]
let airohaChannel: [UInt8] = [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x99, 0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF]

/// Conversa com um fone. Modos: n ruído, a ambiente, t talk-through, p transparência, d automático, o desligado.
class Proto {
    var state: Character?          // modo confirmado pelo fone desde o último clear()
    var address: UInt64?           // endereço Bluetooth que o fone diz ter (é o mesmo do pareamento)
    var error: String?
    var channel: [UInt8]? { nil }  // canal clássico; nil = Bluetooth LE
    var askAddress: [UInt8] { [] }
    var hello: [UInt8]? { nil }    // enviado ao conectar; os comandos esperam `ready`
    var ready: Bool { true }
    var query: [UInt8] { [] }
    func set(_ mode: Character) -> [[UInt8]] { [] }
    func feed(_ data: [UInt8]) {}
    func clear() { state = nil; error = nil }
    func forget() { clear(); address = nil }

    static func make(_ proto: String) -> Proto {
        switch proto {
        case "jbl": return JblAa(old: false)
        case "jblold": return JblAa(old: true)
        case "jbl4": return Jbl4()
        case "airoha": return Airoha()
        case "haylou": return Haylou()
        default: return Samsung()
        }
    }
}

private func refused(_ code: Int) -> String { "O fone recusou o comando (código \(code))." }

/// JBL até 2024 (BLE): AA | comando | tamanho | dados. `old` = geração anterior, com ruído (31) e ambiente (32) separados.
final class JblAa: Proto {
    let old: Bool
    init(old: Bool) { self.old = old }

    override var askAddress: [UInt8] { [0xAA, 0x11, 0] }
    override var query: [UInt8] { old ? [0xAA, 0x21, 1, 0x30] : [0xAA, 0x91, 1, 0x11] }
    override func set(_ m: Character) -> [[UInt8]] {
        if old {
            switch m {
            case "n": return [[0xAA, 0x31, 1, 1]]
            case "a": return [[0xAA, 0x32, 1, 2]]
            case "t": return [[0xAA, 0x32, 1, 1]]
            default: return [[0xAA, 0x31, 1, 0], [0xAA, 0x32, 1, 0]]
            }
        }
        func on(_ c: Character) -> UInt8 { m == c ? 1 : 0 }
        return m == "o" ? [[0xAA, 0x91, 1, 0x13]] : [[0xAA, 0x91, 7, 0x10, 1, on("n"), 2, on("a"), 3, on("t")]]
    }

    override func feed(_ b: [UInt8]) {
        guard b.count >= 4, b[0] == 0xAA else { return }
        if b[1] == 0x12 && b.count >= 29 {  // nome(16) código(2) cor(1) bateria(1) endereço(6, do fim para o começo) versão(3)
            address = b[23...28].reversed().reduce(0) { $0 << 8 | UInt64($1) }
        } else if !old && b[1] == 0x91 && b[3] == 0x12 && b.count >= 10 {
            state = b[5] == 1 ? "n" : b[7] == 1 ? "a" : b[9] == 1 ? "t" : "o"
        } else if old && b[1] == 0x22 && b[3] == 0x30 && b.count >= 6 {
            state = b[4] != 0 ? "n" : b[5] == 1 ? "t" : b[5] == 2 ? "a" : "o"
        }
    }
}

/// JBL de 2025 em diante (BLE): 00 DD | comando(2) | pacotes | índice | tamanho(2) | dados, em little-endian.
/// Dados: [função(2) tamanho(2) valor]. Funções: 18 ruído, 19 ambiente, 1A talk-through (bit 7 = ligado), 0A endereço.
final class Jbl4: Proto {
    private var parts: [UInt8: [UInt8]] = [:]

    private func frame(_ cmd: UInt8, _ data: [UInt8]) -> [UInt8] { [0x00, 0xDD, cmd, 0, 1, 0, UInt8(data.count), 0] + data }
    override var askAddress: [UInt8] { frame(1, [0x0A, 0]) }
    override var query: [UInt8] { frame(1, [0x18, 0, 0x19, 0, 0x1A, 0]) }
    override func set(_ m: Character) -> [[UInt8]] { [frame(2, [m == "a" ? 0x19 : m == "t" ? 0x1A : 0x18, 0, 1, 0, m == "o" ? 0x7F : 0xFF])] }

    override func feed(_ b: [UInt8]) {
        guard b.count >= 8, b[0] == 0, b[1] == 0xDD, Int(b[6]) | Int(b[7]) << 8 == b.count - 8 else { return }
        let cmd = Int(b[2]) | Int(b[3]) << 8
        var at = 8
        if b[5] == 0 {  // o 1º pacote começa com o código de resultado
            guard b.count >= 10 else { return }
            let code = Int(b[8]) | Int(b[9]) << 8
            if code != 0 { error = refused(code); return }
            at = 10
            parts.removeAll()
        }
        guard cmd == 1 || cmd == 3 else { return }
        parts[b[5]] = Array(b[at...])
        guard parts.count == Int(b[4]) else { return }
        let d = parts.keys.sorted().flatMap { parts[$0]! }
        parts.removeAll()
        var on: [Int: Bool] = [:]
        var i = 0
        while i + 4 <= d.count {
            let id = Int(d[i]) | Int(d[i + 1]) << 8, n = Int(d[i + 2]) | Int(d[i + 3]) << 8
            guard i + 4 + n <= d.count else { return }
            if id == 0x0A && n >= 6 { address = d[(i + 4)..<(i + 10)].reduce(0) { $0 << 8 | UInt64($1) } }
            if (0x18...0x1A).contains(id) && n == 1 { on[id] = d[i + 4] & 0x80 != 0 }
            i += 4 + n
        }
        if on[0x18] == true { state = "n" } else if on[0x19] == true { state = "a" } else if on[0x1A] == true { state = "t" } else if on.count == 3 { state = "o" }
    }
}

/// Canal clássico: os bytes chegam em pedaços; junta e entrega quadros inteiros e válidos.
class StreamProto: Proto {
    private var buf: [UInt8] = []
    var head: [UInt8] { [] }
    func total(_ b: ArraySlice<UInt8>) -> Int { 0 }
    func valid(_ f: [UInt8]) -> Bool { false }
    func frame(_ f: [UInt8]) {}

    override func feed(_ data: [UInt8]) {
        buf += data
        // procura em qualquer posição: um byte solto igual ao começo do quadro não pode travar a leitura
        var i = 0
        while i + 7 <= buf.count {
            if buf[i...].starts(with: head) {
                let n = total(buf[i...])
                if i + n <= buf.count {
                    let f = Array(buf[i..<(i + n)])
                    if valid(f) { buf.removeFirst(i + n); frame(f); i = 0; continue }
                }
            }
            i += 1
        }
        if buf.count > 2048 { buf.removeFirst(buf.count - 2048) }
    }
}

/// JBL com chip Airoha (protocolo RACE): 05 | tipo | tamanho(2) | comando(2) | dados. O comando muda com o chip.
final class Airoha: StreamProto {
    private enum Chip { case ab155x, ab1562, ab1568 }
    private var chip: Chip?

    private func race(_ id: Int, _ data: [UInt8]) -> [UInt8] { [0x05, 0x5A, UInt8(data.count + 2), 0, UInt8(id & 255), UInt8(id >> 8)] + data }
    override var channel: [UInt8]? { airohaChannel }
    override var hello: [UInt8]? { race(0x0A00, [0x02, 0x10, 0xE8, 0x03]) }  // nome do chip (NVKEY 1002)
    override var ready: Bool { chip != nil }
    override var query: [UInt8] { race(0x0901, [5, 0]) }
    override func set(_ m: Character) -> [[UInt8]] {
        if m == "o" { return [race(0x0E06, chip == .ab1562 ? [0, 0x0B, 1] : [0, 0x0B])] }
        let first: UInt8 = chip == .ab155x ? 5 : 9  // 1º filtro de passagem de som do chip
        let filter = m == "t" ? first : m == "a" ? first + 1 : 1, kind: UInt8 = m == "n" ? 0 : 4
        switch chip {
        case .ab155x: return [race(0x0E06, [0, 0x0A, filter])]
        case .ab1562: return [race(0x0E06, [0, 0x0A, filter, kind, 1])]
        default: return [race(0x0E06, [0, 0x0A, filter, kind])]
        }
    }

    override var head: [UInt8] { [0x05, 0x5B] }
    override func total(_ b: ArraySlice<UInt8>) -> Int { let s = b.startIndex; return 4 + (Int(b[s + 2]) | Int(b[s + 3]) << 8) }
    private func id(_ f: [UInt8]) -> Int { Int(f[4]) | Int(f[5]) << 8 }
    override func valid(_ f: [UInt8]) -> Bool { f.count >= 7 && [0x0A00, 0x0901, 0x0E06].contains(id(f)) }
    override func frame(_ f: [UInt8]) {
        if id(f) == 0x0A00 && f.count > 8 {
            let name = String(decoding: f[8...], as: UTF8.self).uppercased()
            if name.contains("AB1562") || name.contains("AB1563") { chip = .ab1562 }
            else if name.contains("AB1565") || name.contains("AB1568") || ["AB157", "AB158", "MT"].contains(where: name.hasPrefix) { chip = .ab1568 }
            else { chip = .ab155x }
        } else if id(f) == 0x0901 && f.count >= 10 && f[6] == 5 && f[8] == 0 {
            let first: UInt8 = chip == .ab155x ? 5 : 9
            state = f[9] == 0 ? "o" : f[9] < first ? "n" : f[9] == first ? "t" : "a"
        } else if id(f) == 0x0E06 && f[6] != 0 {
            error = refused(Int(f[6]))
        }
    }
}

/// Haylou: AA BB CC | tipo | comando | tamanho(2) | sequência | dados | DD EE FF.
final class Haylou: StreamProto {
    private static let wire: [Character] = ["o", "n", "p", "?", "d"]  // posição = número do modo no fio
    private var seq: UInt8 = 0

    private func make(_ op: UInt8, _ d: [UInt8]) -> [UInt8] {
        defer { seq &+= 1 }
        return [0xAA, 0xBB, 0xCC, 0xC0, op, 0, UInt8(d.count + 1), seq] + d + [0xDD, 0xEE, 0xFF]
    }
    override var channel: [UInt8]? { haylouChannel }
    override var query: [UInt8] { make(9, [0, 0, 2, 0]) }
    override func set(_ m: Character) -> [[UInt8]] { [make(8, [2, 4, UInt8(Haylou.wire.firstIndex(of: m)!)])] }

    override var head: [UInt8] { [0xAA, 0xBB, 0xCC] }
    override func total(_ b: ArraySlice<UInt8>) -> Int { let s = b.startIndex; return 10 + (Int(b[s + 5]) << 8 | Int(b[s + 6])) }
    override func valid(_ f: [UInt8]) -> Bool { f.count >= 12 && f.suffix(3) == [0xDD, 0xEE, 0xFF] }
    override func frame(_ f: [UInt8]) {
        if (f[4] == 8 || f[4] == 9) && f[7] != 0 { error = refused(Int(f[7])); return }
        guard f[4] == 9 else { return }
        var i = 9  // [n][função][n-1 bytes]...; função 9 = modo de ruído
        while i + 1 < f.count - 3 {
            let n = Int(f[i])
            guard n >= 1, i + n + 1 <= f.count - 3 else { return }
            if f[i + 1] == 9 && n >= 2 && Int(f[i + 2]) < Haylou.wire.count { state = Haylou.wire[Int(f[i + 2])] }
            i += n + 1
        }
    }
}

/// Samsung Galaxy Buds3/Buds4: FD | tamanho(2) | mensagem | dados | CRC16(2) | DD.
final class Samsung: StreamProto {
    private static let wire: [Character] = ["o", "n", "a", "d"]

    static func crc(_ d: ArraySlice<UInt8>) -> Int {
        d.reduce(0) { c, b in (0..<8).reduce(c ^ Int(b) << 8) { x, _ in (x & 0x8000 != 0 ? x << 1 ^ 0x1021 : x << 1) & 0xFFFF } }
    }
    private func make(_ body: [UInt8]) -> [UInt8] {
        let n = body.count + 2, crc = Samsung.crc(body[...])
        return [0xFD, UInt8(n & 255), UInt8(n >> 8)] + body + [UInt8(crc & 255), UInt8(crc >> 8), 0xDD]
    }
    override var channel: [UInt8]? { samsungChannel }
    override var query: [UInt8] { make([0x88, 1, 1, 34]) }  // apresenta o app; o fone responde com o estado completo
    override func set(_ m: Character) -> [[UInt8]] { [make([0x78, UInt8(Samsung.wire.firstIndex(of: m)!)])] }

    override var head: [UInt8] { [0xFD] }
    override func total(_ b: ArraySlice<UInt8>) -> Int { let s = b.startIndex; return 4 + ((Int(b[s + 1]) | Int(b[s + 2]) << 8) & 0x3FF) }
    override func valid(_ f: [UInt8]) -> Bool {
        f.count >= 7 && f.last == 0xDD && Samsung.crc(f[3..<(f.count - 3)]) == Int(f[f.count - 3]) | Int(f[f.count - 2]) << 8
    }
    override func frame(_ f: [UInt8]) {
        let at = f[3] == 0x61 ? 4 + 12 : f[3] == 0x77 ? 4 : 0  // estado completo / mudança de modo
        if at > 0 && at < f.count - 3 && Int(f[at]) < Samsung.wire.count { state = Samsung.wire[Int(f[at])] }
    }
}

extension Catalog {
    /// Modelo de um fone pareado: código do produto (Device ID), depois o nome de fábrica, depois o canal de controle da marca.
    static func find(vendor: Int, product: Int, name: String, haylou: Bool, samsung: Bool) -> PhoneModel? {
        let code = String(format: "%04X", product)
        if vendor == 0x0ECB, let jbl = all.first(where: { $0.brand.hasPrefix("JBL") && $0.pids.split(separator: ",").contains(code[...]) }) { return jbl }
        func has(_ n: String) -> Bool { name.range(of: n, options: .caseInsensitive) != nil }
        // o nome mais longo vence: "JBL Wave Buds 2" também contém "JBL Wave Buds"
        let named = all.filter { has($0.btName) || has($0.fullName) }
        if let best = named.max(by: { a, b in (has(a.btName) ? a.btName : a.fullName).count < (has(b.btName) ? b.btName : b.fullName).count }) { return best }
        // renomeado e sem código conhecido: a marca vem do canal de controle; sem outra pista, o modelo com mais modos
        if haylou || has("haylou") { return all.first { $0.brand == "Haylou" && $0.pids == code } ?? all.first { $0.name == "S40" } }
        return samsung ? all.first { $0.name == "Galaxy Buds3" } : nil
    }
}
