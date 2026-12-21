import Foundation
import SwiftUI

@main
struct JBLHeadphonesApp: App {
    init() {
        // Autoteste da lógica dos protocolos, sem abrir janela nem usar Bluetooth.
        if CommandLine.arguments.contains("--selftest") { exit(Selftest.run() ? 0 : 1) }
    }

    var body: some Scene {
        WindowGroup("JBL Headphones para Mac") { ContentView() }
    }
}
