import Foundation
import IOBluetooth
import IOKit

/// Haylou S30/S40: Bluetooth clássico (RFCOMM via IOBluetooth), protocolo em HaylouProto.
/// O fone precisa estar pareado no macOS (Ajustes do Sistema > Bluetooth).
final class Haylou: Device, IOBluetoothRFCOMMChannelDelegate {
    // UUID 0000FD3D-0000-1000-8000-00805F9B34FB, o mesmo canal que o app Haylou Sound usa.
    static let spp = IOBluetoothSDPUUID(data: Data([0x00, 0x00, 0xFD, 0x3D, 0x00, 0x00, 0x10, 0x00, 0x80, 0x00, 0x00, 0x80, 0x5F, 0x9B, 0x34, 0xFB]))

    private let model: String                 // "S40" ou "S30"
    var address: String?                      // fone escolhido pela detecção automática (nil = escolhe sozinho)
    private let map: [(wire: UInt8, mode: Mode)]
    private var btDevice: IOBluetoothDevice?
    private var channel: IOBluetoothRFCOMMChannel?
    private var buffer: [UInt8] = []
    private var seq: UInt8 = 0
    private var sdpWaiter: CheckedContinuation<Void, Error>?
    private var openWaiter: CheckedContinuation<Void, Error>?
    private var waiter: (op: UInt8, cont: CheckedContinuation<HFrame, Error>)?
    private var timeout: DispatchWorkItem?

    init(name: String, image: String, model: String, wires: [UInt8]) {
        self.model = model
        let chosen = wires.compactMap { w in HaylouProto.all.first { $0.wire == w } }
        self.map = chosen
        super.init(name: name, image: image, modes: chosen.map { $0.mode })
    }

    override func apply(_ key: String?) {
        guard !busy else { return }
        busy = true
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            self.finish(await self.run(key))
        }
    }

    override func close() {
        drop()
        current = nil
        busy = false
    }

    // MARK: - fluxo

    private func next() -> UInt8 { defer { seq &+= 1 }; return seq }

    private func run(_ key: String?) async -> String {
        var last = "Não foi possível falar com o fone."
        for _ in 0..<2 {
            if channel == nil {
                do { try await connect() } catch { return message(error) } // sem conexão não adianta repetir
            }
            do {
                if let key = key {
                    guard let m = map.first(where: { $0.mode.key == key }) else { return "Modo inválido para este fone." }
                    status = "Enviando comando..."
                    let r = try await ask(HaylouProto.setAnc(next(), m.wire), op: 0x08)
                    if r.status != 0 { return "O fone recusou o comando (código \(r.status))." }
                }
                status = "Confirmando o modo..."
                let q = try await ask(HaylouProto.getAnc(next()), op: 0x09)
                let wire = HaylouProto.ancMode(q.attrs)
                if let w = wire, let m = map.first(where: { Int($0.wire) == w }) { return m.mode.key }
                return "Modo não reconhecido (\(wire.map { String($0) } ?? "sem dado"))."
            } catch {
                last = message(error)
                drop()
            }
        }
        return last
    }

    private func message(_ error: Error) -> String {
        (error as? Fail)?.message ?? "Erro: \(error.localizedDescription)"
    }

    private func connect() async throws {
        drop()
        status = "Procurando o fone pareado..."
        // Qualquer nome serve: vale o fone pareado aqui que oferece o canal de controle da Haylou.
        let haylous = Paired.list().filter { $0.isHaylou }
        func score(_ p: PairedDevice) -> Int { (p.haylouModel == model ? 2 : 0) + (p.connected ? 1 : 0) }
        let chosen = haylous.first { $0.device.addressString == address } ?? haylous.max { score($0) < score($1) }
        guard let dev = chosen?.device else {
            throw Fail("Nenhum fone Haylou pareado com este Mac. Pareie o \(name) em Ajustes do Sistema > Bluetooth e deixe o fone ligado.")
        }
        status = "Conectando..."
        if !dev.isConnected() {
            let r = dev.openConnection()
            if r != kIOReturnSuccess { throw Fail("O Mac não conseguiu conectar ao fone (código \(r)).") }
        }
        // 1) descobre o canal RFCOMM do serviço (SDP)
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            sdpWaiter = c
            let r = dev.performSDPQuery(self)
            if r != kIOReturnSuccess { sdpWaiter = nil; c.resume(throwing: Fail("Falha ao consultar o fone (código \(r)).")) }
        }
        guard let record = dev.getServiceRecord(for: Haylou.spp) else {
            throw Fail("O fone não ofereceu o canal de controle. Ele está ligado e o app Haylou do celular, desconectado?")
        }
        var channelID: BluetoothRFCOMMChannelID = 0
        guard record.getRFCOMMChannelID(&channelID) == kIOReturnSuccess else {
            throw Fail("O fone não informou o canal de controle.")
        }
        // 2) abre o canal
        var opened: IOBluetoothRFCOMMChannel?
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            openWaiter = c
            let r = dev.openRFCOMMChannelAsync(&opened, withChannelID: channelID, delegate: self)
            if r != kIOReturnSuccess { openWaiter = nil; c.resume(throwing: Fail("Não consegui abrir o canal (código \(r)).")) }
        }
        btDevice = dev
        channel = opened
        buffer.removeAll()
    }

    private func ask(_ frame: [UInt8], op: UInt8) async throws -> HFrame {
        guard let ch = channel else { throw Fail("Sem conexão com o fone.") }
        return try await withCheckedThrowingContinuation { (c: CheckedContinuation<HFrame, Error>) in
            waiter = (op, c)
            var bytes = frame
            let r = ch.writeSync(&bytes, length: UInt16(bytes.count))
            if r != kIOReturnSuccess {
                waiter = nil
                c.resume(throwing: Fail("Falha ao enviar o comando (código \(r))."))
                return
            }
            let t = DispatchWorkItem { [weak self] in
                guard let self = self, let w = self.waiter, w.op == op else { return }
                self.waiter = nil
                w.cont.resume(throwing: Fail("O fone não respondeu."))
            }
            timeout = t
            DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: t)
        }
    }

    /// Desfaz a conexão do canal de controle (não a conexão de áudio do fone) e acorda quem estiver esperando.
    private func drop() {
        timeout?.cancel()
        let e = Fail("Conexão encerrada.")
        if let c = sdpWaiter { sdpWaiter = nil; c.resume(throwing: e) }
        if let c = openWaiter { openWaiter = nil; c.resume(throwing: e) }
        if let w = waiter { waiter = nil; w.cont.resume(throwing: e) }
        channel?.close()
        channel = nil
        btDevice = nil
        buffer.removeAll()
    }

    // MARK: - callbacks do IOBluetooth (chegam na thread principal)

    @objc func sdpQueryComplete(_ device: IOBluetoothDevice!, status: IOReturn) {
        guard let c = sdpWaiter else { return }
        sdpWaiter = nil
        if status == kIOReturnSuccess { c.resume() } else { c.resume(throwing: Fail("Falha ao consultar o fone (código \(status)).")) }
    }

    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn) {
        guard let c = openWaiter else { return }
        openWaiter = nil
        if error == kIOReturnSuccess { c.resume() } else { c.resume(throwing: Fail("O fone recusou o canal de controle (código \(error)).")) }
    }

    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!, length dataLength: Int) {
        buffer += [UInt8](UnsafeBufferPointer(start: dataPointer.assumingMemoryBound(to: UInt8.self), count: dataLength))
        for f in HaylouProto.parse(&buffer) {
            if let w = waiter, w.op == f.op {
                timeout?.cancel()
                waiter = nil
                w.cont.resume(returning: f)
                break
            }
        }
    }

    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        channel = nil
        if let w = waiter { waiter = nil; timeout?.cancel(); w.cont.resume(throwing: Fail("O fone encerrou a conexão.")) }
    }
}
