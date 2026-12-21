import Foundation
import IOBluetooth

/// Fone pareado com ESTE Mac, identificado pelo perfil Device ID (fabricante/produto) e pelos serviços, não pelo nome.
/// Segurança: o app só controla fones pareados aqui. O fone de outra pessoa por perto aparece no Bluetooth LE,
/// mas não está pareado neste Mac, então é ignorado.
struct PairedDevice {
    let device: IOBluetoothDevice
    let name: String
    let vendor: Int
    let product: Int
    let isHaylou: Bool

    var connected: Bool { device.isConnected() }
    var isWaveBuds2: Bool { Identity.isWaveBuds2(vendor: vendor, product: product) }
    var haylouModel: String { Identity.haylouModel(product: product, name: name) }
}

enum Paired {
    private static let deviceID = IOBluetoothSDPUUID(uuid16: 0x1200)   // PnP Information (Device ID)

    /// Lê os registros SDP que o macOS guardou ao parear (sem conectar no fone).
    static func list() -> [PairedDevice] {
        let devices = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
        return devices.map { d in
            let record = d.getServiceRecord(for: deviceID)
            func number(_ attribute: UInt16) -> Int {
                record?.getAttributeDataElement(BluetoothSDPServiceAttributeID(attribute))?.getNumberValue()?.intValue ?? 0
            }
            let name = d.name ?? ""
            let haylou = d.getServiceRecord(for: Haylou.spp) != nil || name.range(of: "haylou", options: .caseInsensitive) != nil
            return PairedDevice(device: d, name: name, vendor: number(0x0201), product: number(0x0202), isHaylou: haylou)
        }
    }
}
