import CoreBluetooth
import Foundation
import IOBluetooth
import IOKit

struct Fail: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

/// Espera na thread principal, onde chegam todos os avisos do Bluetooth.
@MainActor func wait(_ ms: Int, until done: () -> Bool) async -> Bool {
    let end = Date().addingTimeInterval(Double(ms) / 1000)
    while Date() < end {
        if done() { return true }
        try? await Task.sleep(nanoseconds: 25_000_000)
    }
    return done()
}

/// Canal aberto com um fone pareado neste Mac.
class Link: NSObject {
    var received: (([UInt8]) -> Void)?
    var alive: Bool { false }
    func write(_ data: [UInt8]) throws {}
    func close() { received = nil }

    /// Abre o canal certo para o modelo e confere a identidade do fone.
    @MainActor static func open(_ me: PairedDevice, _ model: PhoneModel, _ proto: Proto, _ status: (String) -> Void) async throws -> Link {
        if let channel = proto.channel { return try await SppLink.connect(me, channel, proto, status) }
        return try await BleLink.connect(me, model, proto, status)
    }
}

// MARK: - Bluetooth LE (JBL)

/// Um só gerenciador para o app todo, criado no primeiro uso para não pedir Bluetooth sem necessidade.
final class Central: NSObject, CBCentralManagerDelegate {
    static let shared = Central()
    private var manager: CBCentralManager?
    private var seen: [UUID: (peripheral: CBPeripheral, rssi: Int)] = [:]
    private var accept: (String, Data?) -> Bool = { _, _ in false }

    @MainActor func ready() async throws {
        if manager == nil { manager = CBCentralManager(delegate: self, queue: .main) }
        // na primeira vez o macOS mostra o pedido de permissão: dá tempo de responder
        _ = await wait(60_000) { ![.unknown, .resetting].contains(self.manager!.state) }
        switch manager!.state {
        case .poweredOn: return
        case .unauthorized: throw Fail("Sem permissão de Bluetooth. Libere em Ajustes do Sistema > Privacidade e Segurança > Bluetooth.")
        case .poweredOff: throw Fail("Bluetooth desligado.")
        default: throw Fail("O Bluetooth deste Mac não respondeu.")
        }
    }

    /// Fones que podem ser o pareado: os já ligados ao Mac, depois os que anunciam, do sinal mais forte para o mais fraco.
    @MainActor func scan(_ service: CBUUID, accept: @escaping (String, Data?) -> Bool) async -> [CBPeripheral] {
        self.accept = accept
        seen.removeAll()
        let known = manager!.retrieveConnectedPeripherals(withServices: [service])
        manager!.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        if await wait(known.isEmpty ? 10_000 : 1500, until: { !self.seen.isEmpty }) { _ = await wait(1500) { false } }
        manager!.stopScan()
        return known + seen.values.sorted { $0.rssi > $1.rssi }.prefix(6).map(\.peripheral)
    }

    @MainActor func connect(_ p: CBPeripheral) async -> Bool {
        manager!.connect(p, options: nil)
        return await wait(12_000) { p.state == .connected }
    }
    func disconnect(_ p: CBPeripheral) { manager?.cancelPeripheralConnection(p) }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {}
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? ""
        guard RSSI.intValue != 127, accept(name, advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data) else { return }  // 127 = sem sinal
        if (seen[peripheral.identifier]?.rssi ?? Int.min) < RSSI.intValue { seen[peripheral.identifier] = (peripheral, RSSI.intValue) }
    }
}

/// Fones JBL. O anúncio LE não diz de quem é o fone, então a identidade é conferida depois de conectar.
final class BleLink: Link, CBPeripheralDelegate {
    static let service = CBUUID(string: "65786365-6c70-6f69-6e74-2e636f6d0000")
    static let rxUUID = CBUUID(string: "65786365-6c70-6f69-6e74-2e636f6d0001")
    static let txUUID = CBUUID(string: "65786365-6c70-6f69-6e74-2e636f6d0002")

    private let peripheral: CBPeripheral
    private var tx: CBCharacteristic?
    private var opened: Bool?   // nil = ainda abrindo
    private init(_ p: CBPeripheral) { peripheral = p }
    override var alive: Bool { tx != nil && peripheral.state == .connected }

    @MainActor static func connect(_ me: PairedDevice, _ model: PhoneModel, _ proto: Proto, _ status: (String) -> Void) async throws -> Link {
        status("Procurando o fone...")
        try await Central.shared.ready()
        let names = Set([me.name, model.btName, model.fullName].filter { !$0.isEmpty }.flatMap { [$0, $0 + "-LE", "LE-" + $0] }.map { $0.lowercased() })
        let codes = model.pids.split(separator: ",").compactMap { UInt16($0, radix: 16) }
        let found = await Central.shared.scan(service) { name, maker in
            if names.contains(name.lowercased()) { return true }
            // JBL novos anunciam o código do produto no bloco do fabricante (Harman = 0x0ECB)
            guard let m = maker.map([UInt8].init), m.count >= 4, m[0] == 0xCB, m[1] == 0x0E else { return false }
            return codes.contains(UInt16(m[3]) << 8 | UInt16(m[2]))
        }
        if found.isEmpty { throw Fail("Fone não encontrado. Ele está ligado e perto do Mac? O app do celular precisa estar fechado.") }

        // Trava de segurança: entre os fones iguais por perto, só serve o que disser ter o endereço pareado aqui.
        // Aos outros vai apenas a pergunta de identidade, nunca um comando.
        var other = false, silent = false
        for p in found {
            status("Conectando...")
            let link = BleLink(p)
            link.received = proto.feed
            guard await link.open() else { link.close(); continue }
            status("Conferindo se é o seu fone...")
            for _ in 0..<2 where proto.address == nil {
                try link.write(proto.askAddress)
                _ = await wait(2500) { proto.address != nil }
            }
            if proto.address == me.address { return link }
            if proto.address == nil { silent = true } else { other = true }
            link.close()
            proto.forget()
        }
        throw Fail(silent ? "Achei um fone deste modelo, mas ele não confirmou a identidade. Por segurança, nada foi enviado."
            : other ? "Só achei fones de outras pessoas por perto. O seu está ligado e fora do estojo?"
            : "O fone não aceitou a conexão. O app do celular está aberto?")
    }

    @MainActor private func open() async -> Bool {
        guard await Central.shared.connect(peripheral) else { return false }
        peripheral.delegate = self
        peripheral.discoverServices([BleLink.service])
        _ = await wait(12_000) { self.opened != nil }
        return opened == true
    }

    override func write(_ data: [UInt8]) throws {
        guard let tx = tx else { throw Fail("Conexão encerrada pelo fone.") }
        peripheral.writeValue(Data(data), for: tx, type: .withoutResponse)
    }
    override func close() {
        super.close()
        tx = nil
        Central.shared.disconnect(peripheral)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let s = peripheral.services?.first(where: { $0.uuid == BleLink.service }) else { opened = false; return }
        peripheral.discoverCharacteristics([BleLink.rxUUID, BleLink.txUUID], for: s)
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        tx = service.characteristics?.first { $0.uuid == BleLink.txUUID }
        guard tx != nil, let rx = service.characteristics?.first(where: { $0.uuid == BleLink.rxUUID }) else { opened = false; return }
        peripheral.setNotifyValue(true, for: rx)
    }
    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) { opened = error == nil }
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let data = characteristic.value { received?([UInt8](data)) }
    }
}

// MARK: - Bluetooth clássico (chip Airoha, Haylou, Samsung)

/// O canal é aberto no próprio fone pareado, então é sempre o fone certo.
final class SppLink: Link, IOBluetoothRFCOMMChannelDelegate {
    private var channel: IOBluetoothRFCOMMChannel?
    private var sdp: IOReturn?
    private var opened: IOReturn?
    override var alive: Bool { channel != nil }

    @MainActor static func connect(_ me: PairedDevice, _ uuid: [UInt8], _ proto: Proto, _ status: (String) -> Void) async throws -> Link {
        status("Conectando...")
        let dev = me.device, link = SppLink()
        if !dev.isConnected() {
            let r = dev.openConnection()
            if r != kIOReturnSuccess { throw Fail("O Mac não conseguiu conectar ao fone (código \(r)). Ele está ligado?") }
        }
        // o número do canal pode mudar: pergunta ao fone antes de abrir
        if dev.performSDPQuery(link) == kIOReturnSuccess { _ = await wait(10_000) { link.sdp != nil } }
        var id: BluetoothRFCOMMChannelID = 0
        guard let record = dev.getServiceRecord(for: IOBluetoothSDPUUID(data: Data(uuid))), record.getRFCOMMChannelID(&id) == kIOReturnSuccess else {
            throw Fail("O fone não ofereceu o canal de controle. Ele está ligado e desconectado do app do celular?")
        }
        link.received = proto.feed
        var ch: IOBluetoothRFCOMMChannel?
        let r = dev.openRFCOMMChannelAsync(&ch, withChannelID: id, delegate: link)
        if r != kIOReturnSuccess { throw Fail("Não consegui abrir o canal (código \(r)).") }
        guard await wait(10_000, until: { link.opened != nil }), link.opened == kIOReturnSuccess else {
            ch?.close()
            throw Fail("O fone recusou o canal de controle. O app do celular está aberto?")
        }
        link.channel = ch
        return link
    }

    override func write(_ data: [UInt8]) throws {
        guard let channel = channel else { throw Fail("Conexão encerrada pelo fone.") }
        var bytes = data
        let r = channel.writeSync(&bytes, length: UInt16(bytes.count))
        if r != kIOReturnSuccess { throw Fail("Falha ao enviar o comando (código \(r)).") }
    }
    /// Fecha só o canal de controle, não a conexão de áudio do fone.
    override func close() {
        super.close()
        channel?.close()
        channel = nil
    }

    @objc func sdpQueryComplete(_ device: IOBluetoothDevice!, status: IOReturn) { sdp = status }
    func rfcommChannelOpenComplete(_ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn) { opened = error }
    func rfcommChannelData(_ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!, length dataLength: Int) {
        received?([UInt8](UnsafeRawBufferPointer(start: dataPointer, count: dataLength)))
    }
    func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) { channel = nil }
}
