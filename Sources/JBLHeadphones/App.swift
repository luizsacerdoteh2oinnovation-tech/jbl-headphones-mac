import Foundation
import SwiftUI

@main
struct JBLHeadphonesApp: App {
    init() {
        let args = CommandLine.arguments
        if args.contains("--diag") { Diagnostics.run(cycle: args.contains("--modos")) }
        if args.contains("--booster") { Diagnostics.booster() }
    }

    var body: some Scene {
        WindowGroup("JBL Headphones para Mac") { ContentView() }
    }
}

/// Diagnóstico pelo Terminal, sem abrir janela: mostra os fones pareados, qual o app escolhe e o modo atual.
/// Uso: "/Applications/JBL Headphones.app/Contents/MacOS/JBLHeadphones" --diag   (com --modos, passa por todos os modos do fone)
enum Diagnostics {
    static func run(cycle: Bool) -> Never {
        Task { @MainActor in
            let list = await Paired.refreshed()
            for p in list {
                print(String(format: "pareado: %012llX | %@ | VID %04X PID %04X | conectado=%@ | %@", p.address, p.name, p.vendor, p.product,
                             p.connected ? "sim" : "não", p.model?.fullName ?? "fora do catálogo"))
            }
            guard let pick = Paired.pick(list), let model = pick.model else { print("detectado: nenhum"); exit(1) }
            print("detectado: \(model.fullName)")
            let phone = Headphone(model)
            phone.address = pick.address
            print("modo atual: \(await phone.run(nil))")
            if cycle { for m in phone.modes { print("trocar para \(m.key): \(await phone.run(m.key))") } }
            phone.close()
            exit(0)
        }
        RunLoop.main.run()
        exit(1)
    }

    /// Mede o booster de verdade por alguns segundos: precisa ter som tocando.
    static func booster() -> Never {
        let before = UserDefaults.standard.integer(forKey: "booster")
        let b = Booster()
        b.set(Gain.max)
        Task { @MainActor in
            let started = await wait(8000) { b.running && b.meter.pointee.output > 0 }
            var i: Float = 0, o: Float = 0
            _ = await wait(1500) { i = max(i, b.meter.pointee.input); o = max(o, b.meter.pointee.output); return false }
            print("booster: \(started ? "ligado" : "parado") | entrada \(i) | saída \(o) | \(b.status)")
            b.set(before)
            b.stop()
            exit(started ? 0 : 1)
        }
        RunLoop.main.run()
        exit(1)
    }
}
