import Foundation
import IOBluetooth
import IOKit

/// Fone pareado com ESTE Mac, identificado pelo que o macOS guardou ao parear (Device ID e serviços), não só pelo nome.
/// Segurança: o app só controla fones pareados aqui. O fone de outra pessoa por perto aparece no Bluetooth LE,
/// mas não está pareado neste Mac, então é ignorado.
struct PairedDevice {
    let device: IOBluetoothDevice
    let name: String
    let vendor, product: Int
    let model: PhoneModel?

    var connected: Bool { device.isConnected() }
    var address: UInt64 { UInt64((device.addressString ?? "").filter(\.isHexDigit), radix: 16) ?? 0 }
}

enum Paired {
    /// Lê os registros SDP que o macOS guardou ao parear (sem conectar no fone).
    static func list() -> [PairedDevice] {
        ((IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []).map { d in
            func offers(_ channel: [UInt8]) -> Bool { d.getServiceRecord(for: IOBluetoothSDPUUID(data: Data(channel))) != nil }
            let record = d.getServiceRecord(for: IOBluetoothSDPUUID(uuid16: 0x1200))  // PnP Information (Device ID)
            func number(_ attribute: UInt16) -> Int { record?.getAttributeDataElement(attribute)?.getNumberValue()?.intValue ?? 0 }
            let name = d.name ?? "", vendor = number(0x0201), product = number(0x0202)
            let model = Catalog.find(vendor: vendor, product: product, name: name, haylou: offers(haylouChannel), samsung: offers(samsungChannel))
            return PairedDevice(device: d, name: name, vendor: vendor, product: product, model: model)
        }
    }

    /// Como `list`, mas pergunta os serviços a um fone conectado que o Mac ainda não soube identificar (renomeado, por exemplo).
    @MainActor static func refreshed() async -> [PairedDevice] {
        for unknown in list() where unknown.connected && unknown.model == nil {
            let q = ServiceQuery()
            if unknown.device.performSDPQuery(q) == kIOReturnSuccess { _ = await wait(6000) { q.done } }
        }
        return list()
    }

    /// O fone que o app deve usar ao abrir: o conectado primeiro; entre os demais, o que tem modos para trocar.
    static func pick(_ list: [PairedDevice]) -> PairedDevice? {
        list.filter { $0.model != nil }.max { score($0) < score($1) }
    }
    private static func score(_ p: PairedDevice) -> Int { (p.connected ? 2 : 0) + (p.model!.modes.isEmpty ? 0 : 1) }
}

private final class ServiceQuery: NSObject {
    var done = false
    @objc func sdpQueryComplete(_ device: IOBluetoothDevice!, status: IOReturn) { done = true }
}
