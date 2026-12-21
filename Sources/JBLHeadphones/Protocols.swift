import Foundation

// Lógica pura dos protocolos (sem Bluetooth), igual à do app de Windows e coberta por `--selftest`.

/// `key` = texto que o fone confirma (o app compara com ele); `label` = texto do botão.
struct Mode: Identifiable, Equatable {
    let key: String
    let label: String
    var id: String { key }
}

// MARK: - JBL Wave Buds 2 (BLE)

enum WaveBudsProto {
    static let modes: [Mode] = [
        Mode(key: "Cancelamento de ruído", label: "Cancelar ruído"),
        Mode(key: "Ambiente", label: "Ambiente"),
        Mode(key: "Talk-through", label: "Talk-through"),
        Mode(key: "Desligado", label: "Desligado"),
    ]
    static let commands: [String: [UInt8]] = [
        "Cancelamento de ruído": [0xAA, 0x91, 0x07, 0x10, 1, 1, 2, 0, 3, 0],
        "Ambiente": [0xAA, 0x91, 0x07, 0x10, 1, 0, 2, 1, 3, 0],
        "Talk-through": [0xAA, 0x91, 0x07, 0x10, 1, 0, 2, 0, 3, 1],
        "Desligado": [0xAA, 0x91, 0x01, 0x13],
    ]
    static let query: [UInt8] = [0xAA, 0x91, 0x01, 0x11]

    /// Resposta: AA 91 07 12 <anc> <ambiente> <talk-through> ... (posições 5, 7 e 9). Devolve a key do modo.
    static func parse(_ b: [UInt8]) -> String {
        if b.count >= 10 {
            if b[5] == 1 { return modes[0].key }
            if b[7] == 1 { return modes[1].key }
            if b[9] == 1 { return modes[2].key }
        }
        return modes[3].key
    }
}

// MARK: - Haylou S30 / S40 (Bluetooth clássico, RFCOMM)
// Lido do app oficial Haylou Sound v1.5.8. Quadro: AA BB CC | tipo | opcode | tamanho(2) | sn | dados | DD EE FF.
// Trocar modo: opcode 08, dados 02 04 <modo>. Ler modo: opcode 09, dados 00 00 02 00 (resposta: atributo 09 = modo).
// Modo no fio: 0 desligado, 1 ruído, 2 transparência, 4 automático.

struct HFrame {
    let op: UInt8
    let status: UInt8
    let attrs: [UInt8]
}

enum HaylouProto {
    static let all: [(wire: UInt8, mode: Mode)] = [
        (1, Mode(key: "Cancelamento de ruído", label: "Cancelar ruído")),
        (2, Mode(key: "Transparência", label: "Transparência")),
        (4, Mode(key: "Automático", label: "Automático")),
        (0, Mode(key: "Desligado", label: "Desligado")),
    ]

    static func frame(_ opcode: UInt8, _ sn: UInt8, _ data: [UInt8]) -> [UInt8] {
        let n = UInt16(data.count + 1)
        return [0xAA, 0xBB, 0xCC, 0xC0, opcode, UInt8(n >> 8), UInt8(n & 0xFF), sn] + data + [0xDD, 0xEE, 0xFF]
    }
    static func setAnc(_ sn: UInt8, _ wire: UInt8) -> [UInt8] { frame(0x08, sn, [2, 4, wire]) }
    static func getAnc(_ sn: UInt8) -> [UInt8] { frame(0x09, sn, [0, 0, 2, 0]) }

    private static func find(_ b: [UInt8]) -> Int? {
        if b.count < 3 { return nil }
        for i in 0...(b.count - 3) where b[i] == 0xAA && b[i + 1] == 0xBB && b[i + 2] == 0xCC { return i }
        return nil
    }

    /// Tira do buffer os quadros completos. Resposta: tipo, opcode, tamanho(2), status, sn, atributos.
    static func parse(_ b: inout [UInt8]) -> [HFrame] {
        var out: [HFrame] = []
        while true {
            guard let s = find(b) else {
                if b.count > 2 { b.removeFirst(b.count - 2) }
                return out
            }
            if s > 0 { b.removeFirst(s) }
            if b.count < 7 { return out }
            let len = (Int(b[5]) << 8) | Int(b[6])
            let total = 10 + len
            if b.count < total { return out }
            let f = Array(b[0..<total])
            b.removeFirst(total)
            if len < 2 || f[total - 3] != 0xDD || f[total - 2] != 0xEE || f[total - 1] != 0xFF { continue } // quadro inválido: descarta
            out.append(HFrame(op: f[4], status: f[7], attrs: Array(f[9..<(9 + len - 2)])))
        }
    }

    /// Atributos: [n][id][n-1 bytes]... O id 9 é o estado do ruído.
    static func ancMode(_ a: [UInt8]) -> Int? {
        var i = 0
        while i + 1 < a.count {
            let n = Int(a[i])
            if n < 1 || i + n + 1 > a.count { return nil }
            if a[i + 1] == 9 && n >= 2 { return Int(a[i + 2]) }
            i += n + 1
        }
        return nil
    }
}

// MARK: - identificação sem depender do nome

enum Identity {
    /// JBL Wave Buds 2 pelo perfil Device ID do Bluetooth: fabricante Harman (0x0ECB), produto 0x2100.
    static func isWaveBuds2(vendor: Int, product: Int) -> Bool { vendor == 0x0ECB && product == 0x2100 }

    /// Modelo Haylou: PID do app Haylou (S40 = 34, S30 = 20), depois o nome; sem pista vira S40 (o perfil com mais modos).
    static func haylouModel(product: Int, name: String) -> String {
        if product == 34 { return "S40" }
        if product == 20 { return "S30" }
        return name.range(of: "S30", options: .caseInsensitive) != nil ? "S30" : "S40"
    }
}

// MARK: - autoteste

enum Selftest {
    static func run() -> Bool {
        func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02X", $0) }.joined() }
        var ok = hex(HaylouProto.setAnc(5, 1)) == "AABBCCC0080004050204" + "01DDEEFF"
        ok = ok && hex(HaylouProto.getAnc(3)) == "AABBCCC0090005030000" + "0200DDEEFF"

        // status 0, sn 7, atributo 09 = 4 (automático); chegando em dois pedaços, com lixo antes
        let resp: [UInt8] = [0xAA, 0xBB, 0xCC, 0x00, 0x09, 0x00, 0x05, 0x00, 0x07, 0x02, 0x09, 0x04, 0xDD, 0xEE, 0xFF]
        var buf: [UInt8] = [1, 2] + resp[0..<6]
        ok = ok && HaylouProto.parse(&buf).isEmpty
        buf += resp[6...]
        let frames = HaylouProto.parse(&buf)
        ok = ok && frames.count == 1 && frames[0].op == 9 && frames[0].status == 0
            && HaylouProto.ancMode(frames[0].attrs) == 4 && buf.isEmpty
        ok = ok && HaylouProto.ancMode([2, 3, 1, 2, 9, 1]) == 1 && HaylouProto.ancMode([2, 3, 1]) == nil && HaylouProto.ancMode([9, 9]) == nil

        func reply(_ a: UInt8, _ m: UInt8, _ t: UInt8) -> [UInt8] { [0xAA, 0x91, 0x07, 0x12, 1, a, 2, m, 3, t] }
        ok = ok && WaveBudsProto.parse(reply(1, 0, 0)) == "Cancelamento de ruído" && WaveBudsProto.parse(reply(0, 1, 0)) == "Ambiente"
            && WaveBudsProto.parse(reply(0, 0, 1)) == "Talk-through" && WaveBudsProto.parse(reply(0, 0, 0)) == "Desligado"
            && WaveBudsProto.parse([0xAA, 0x91]) == "Desligado" && WaveBudsProto.commands.count == 4

        ok = ok && Identity.isWaveBuds2(vendor: 0x0ECB, product: 0x2100) && !Identity.isWaveBuds2(vendor: 0x005D, product: 0x223B)
            && Identity.haylouModel(product: 34, name: "Meu fone") == "S40" && Identity.haylouModel(product: 20, name: "x") == "S30"
            && Identity.haylouModel(product: 0, name: "HAYLOU S30") == "S30" && Identity.haylouModel(product: 0, name: "Fone do Luiz") == "S40"
        return ok
    }
}
