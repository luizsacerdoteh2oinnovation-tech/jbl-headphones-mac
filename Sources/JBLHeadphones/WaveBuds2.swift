import CoreBluetooth
import Foundation

/// JBL Wave Buds 2: Bluetooth Low Energy (CoreBluetooth).
final class WaveBuds2: Device, CBCentralManagerDelegate, CBPeripheralDelegate {
    static let service = CBUUID(string: "65786365-6c70-6f69-6e74-2e636f6d0000")
    static let rxUUID = CBUUID(string: "65786365-6c70-6f69-6e74-2e636f6d0001")
    static let txUUID = CBUUID(string: "65786365-6c70-6f69-6e74-2e636f6d0002")
    static let advName = "JBL Wave Buds 2-LE"
    static let notPaired = "Nenhum JBL Wave Buds 2 pareado com este Mac. Pareie o seu fone em Ajustes do Sistema > Bluetooth. "
        + "Por segurança, o app só controla fones pareados aqui."

    private var central: CBCentralManager?
    private var names: Set<String> = []                                   // nomes BLE aceitos (do fone pareado aqui)
    private var candidates: [UUID: (peripheral: CBPeripheral, rssi: Int)] = [:]
    private var picking = false
    private var peripheral: CBPeripheral?
    private var rx: CBCharacteristic?
    private var tx: CBCharacteristic?
    private var pending: [UInt8]?       // comando a enviar assim que conectar (nil = só consultar)
    private var wantScan = false
    private var scanTimeout: DispatchWorkItem?
    private var replyTimeout: DispatchWorkItem?

    init() {
        super.init(name: "JBL Wave Buds 2", image: "welcome_wave_buds_2", modes: WaveBudsProto.modes)
    }

    override func apply(_ key: String?) {
        guard !busy else { return }
        busy = true
        pending = key.flatMap { WaveBudsProto.commands[$0] }
        if tx != nil { run(); return }
        // Trava de segurança: o anúncio BLE do fone não diz de quem ele é; só seguimos se um Wave Buds 2
        // estiver pareado com ESTE Mac (identificado pelo Device ID, não pelo nome).
        let mine = Paired.list().filter { $0.isWaveBuds2 }
        guard !mine.isEmpty else { finish(WaveBuds2.notPaired); return }
        names = Set(mine.map { $0.name + "-LE" } + [WaveBuds2.advName])
        status = "Procurando o fone..."
        wantScan = true
        if central == nil { central = CBCentralManager(delegate: self, queue: .main) } // só aqui, para não pedir Bluetooth sem necessidade
        if central?.state == .poweredOn { scan() }   // senão, centralManagerDidUpdateState retoma
    }

    override func close() {
        scanTimeout?.cancel()
        replyTimeout?.cancel()
        central?.stopScan()
        if let p = peripheral { central?.cancelPeripheralConnection(p) }
        tx = nil; rx = nil; peripheral = nil
        current = nil
        busy = false
    }

    // MARK: - fluxo

    private func scan() {
        guard let central = central else { return }
        wantScan = false
        candidates.removeAll()
        picking = false
        // O fone para de anunciar quando já está conectado: tenta primeiro os que o sistema já conhece.
        if let known = central.retrieveConnectedPeripherals(withServices: [WaveBuds2.service])
            .first(where: { names.contains($0.name ?? "") }) {
            connect(known); return
        }
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        let t = DispatchWorkItem { [weak self] in
            self?.fail("Fone não encontrado. Ele está ligado e perto do Mac? O app JBL do celular precisa estar fechado.")
        }
        scanTimeout = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 10, execute: t)
    }

    private func connect(_ p: CBPeripheral) {
        scanTimeout?.cancel()
        status = "Conectando..."
        peripheral = p
        p.delegate = self
        central?.connect(p, options: nil)
    }

    private func write(_ bytes: [UInt8]) {
        guard let p = peripheral, let t = tx else { return }
        p.writeValue(Data(bytes), for: t, type: .withoutResponse)
    }

    private func run() {
        if let cmd = pending {
            status = "Enviando comando..."
            pending = nil
            write(cmd)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.sendQuery() }
        } else {
            sendQuery()
        }
    }

    private func sendQuery() {
        status = "Confirmando o modo..."
        write(WaveBudsProto.query)
        let t = DispatchWorkItem { [weak self] in self?.fail("O fone não confirmou o modo.") }
        replyTimeout = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: t)
    }

    private func fail(_ message: String) {
        scanTimeout?.cancel()
        replyTimeout?.cancel()
        central?.stopScan()
        let p = peripheral
        tx = nil; rx = nil; peripheral = nil
        if let p = p { central?.cancelPeripheralConnection(p) }
        finish(message)
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if wantScan { scan() }
        case .unauthorized:
            fail("Sem permissão de Bluetooth. Libere em Ajustes do Sistema > Privacidade e Segurança > Bluetooth.")
        case .poweredOff:
            fail("Bluetooth desligado.")
        case .unsupported:
            fail("Este Mac não suporta Bluetooth Low Energy.")
        default:
            break
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? ""
        let rssi = RSSI.intValue
        guard names.contains(name), rssi != 127 else { return }   // 127 = sinal indisponível
        if (candidates[peripheral.identifier]?.rssi ?? Int.min) < rssi { candidates[peripheral.identifier] = (peripheral, rssi) }
        guard !picking else { return }
        // Junta os anúncios por alguns segundos e fica com o de sinal mais forte (o fone no seu ouvido, não o do vizinho).
        // shortcut: o sinal mais forte é uma heurística; com dois Wave Buds 2 pareados em Macs vizinhos ainda pode escolher o outro.
        picking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in self?.pickBest() }
    }

    private func pickBest() {
        central?.stopScan()
        picking = false
        // busy == false: a operação já terminou (falha ou fechamento) enquanto juntávamos anúncios; não conecta mais.
        guard busy, peripheral == nil, let best = candidates.values.max(by: { $0.rssi < $1.rssi }) else { return }
        candidates.removeAll()
        connect(best.peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([WaveBuds2.service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        fail("O fone não aceitou a conexão. O app JBL do celular está aberto?")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        tx = nil; rx = nil; self.peripheral = nil
        if !busy && current != nil { current = nil; status = "Desconectado" }
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let s = peripheral.services?.first(where: { $0.uuid == WaveBuds2.service }) else {
            fail("O fone não tem o serviço esperado."); return
        }
        peripheral.discoverCharacteristics([WaveBuds2.rxUUID, WaveBuds2.txUUID], for: s)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for c in service.characteristics ?? [] {
            if c.uuid == WaveBuds2.rxUUID { rx = c } else if c.uuid == WaveBuds2.txUUID { tx = c }
        }
        guard let notify = rx, tx != nil else { fail("O fone não expôs os canais esperados."); return }
        peripheral.setNotifyValue(true, for: notify)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error { fail("Erro: " + error.localizedDescription); return }
        run()
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == WaveBuds2.rxUUID, let data = characteristic.value else { return }
        let b = [UInt8](data)
        guard b.count >= 4, b[0] == 0xAA, b[1] == 0x91, b[3] == 0x12 else { return }
        replyTimeout?.cancel()
        finish(WaveBudsProto.parse(b))
    }
}
