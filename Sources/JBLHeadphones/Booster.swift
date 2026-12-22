import CoreAudio
import Foundation

/// Conta do ganho, separada para o autoteste.
enum Gain {
    static let max = 6  // shortcut: teto fixo de +6 dB, acima disso o fone distorce; subir só com teste de ouvido.
    static func factor(_ db: Int) -> Float { powf(10, Float(db) / 20) }
    /// Amplifica e segura o pico: acima de 0,8 comprime suavemente e nunca passa de 1, para não estalar.
    @inline(__always) static func apply(_ x: Float, _ g: Float) -> Float {
        let y = x * g, a = abs(y)
        return a <= 0.8 ? y : (y < 0 ? -1 : 1) * (0.8 + 0.2 * tanhf((a - 0.8) / 0.2))
    }
}

/// O que o app e a rotina de áudio (que roda em outra thread) trocam entre si.
struct Meter {
    var gain: Float = 1
    var heard = false          // já chegou som de verdade
    var input: Float = 0       // picos, para o diagnóstico
    var output: Float = 0
}

/// Booster do sistema (macOS 14.2+): captura o som dos outros apps, cala o original e toca de novo, mais alto, na mesma saída.
/// Funciona com qualquer fone ou caixa, porque age na saída em uso.
final class Booster: ObservableObject {
    @Published private(set) var db = 0
    @Published private(set) var status = ""

    let meter = UnsafeMutablePointer<Meter>.allocate(capacity: 1)
    private var tap: AudioObjectID = 0, aggregate: AudioObjectID = 0
    private var proc: AudioDeviceIOProcID?
    private var output: AudioObjectID = 0
    private var muted = false
    private var timer: Timer?

    init() {
        meter.initialize(to: Meter())
        set(min(Gain.max, max(0, UserDefaults.standard.integer(forKey: "booster"))))
    }

    func set(_ value: Int) {
        db = value
        UserDefaults.standard.set(value, forKey: "booster")
        meter.pointee.gain = Gain.factor(value)
        if value == 0 { stop(); timer?.invalidate(); timer = nil; status = "Desligado: o som sai no volume original."; return }
        guard #available(macOS 14.2, *) else { status = "O booster precisa do macOS 14.2 ou mais novo."; return }
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in self?.check() }
        }
        check()
    }

    /// Liga, troca de saída quando o fone muda e só cala o som original depois de confirmar que a captura funciona:
    /// sem a permissão o macOS entrega silêncio, e calar o original deixaria o usuário sem som nenhum.
    private func check() {
        guard #available(macOS 14.2, *) else { return }
        let now = Booster.defaultOutput()
        if now != output || proc == nil { stop(); output = now; meter.pointee.heard = false }
        do {
            if proc == nil { try start(mute: false) } else if meter.pointee.heard && !muted { stop(); try start(mute: true) }
            let name = Booster.text(output, kAudioObjectPropertyName)
            status = muted ? "+\(db) dB em \"\(name)\""
                : "Começa assim que tocar algum som. Se já houver som tocando, libere em Ajustes do Sistema > Privacidade e Segurança > Gravação de Áudio do Sistema."
        } catch {
            stop()
            status = (error as? Fail)?.message ?? "Erro no booster."
        }
    }

    @available(macOS 14.2, *)
    private func start(mute: Bool) throws {
        // o próprio app fica de fora, senão ele capturaria o que toca e o som realimentaria
        var pid = ProcessInfo.processInfo.processIdentifier, me: AudioObjectID = 0, size = UInt32(MemoryLayout<AudioObjectID>.size)
        var address = Booster.global(kAudioHardwarePropertyTranslatePIDToProcessObject)
        let r = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, UInt32(MemoryLayout<pid_t>.size), &pid, &size, &me)
        guard r == noErr, me != kAudioObjectUnknown else { throw Fail("O macOS não liberou a captura de som (código \(r)).") }
        let about = CATapDescription(stereoGlobalTapButExcludeProcesses: [me])
        about.isPrivate = true
        about.muteBehavior = mute ? .mutedWhenTapped : .unmuted
        try Booster.ok(AudioHardwareCreateProcessTap(about, &tap), "capturar o som")

        let uid = Booster.text(output, kAudioDevicePropertyDeviceUID)
        let device: [String: Any] = [
            kAudioAggregateDeviceNameKey: "JBL Headphones Booster", kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: uid, kAudioAggregateDeviceIsPrivateKey: true, kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true, kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: uid]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: about.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]],
        ]
        try Booster.ok(AudioHardwareCreateAggregateDevice(device as CFDictionary, &aggregate), "usar esta saída")

        let meter = self.meter
        try Booster.ok(AudioDeviceCreateIOProcIDWithBlock(&proc, aggregate, nil) { _, input, _, output, _ in
            let ins = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)), outs = UnsafeMutableAudioBufferListPointer(output)
            for o in outs { if let d = o.mData { memset(d, 0, Int(o.mDataByteSize)) } }
            // a captura é sempre a última entrada (antes dela podem vir microfones da própria saída)
            guard let tap = ins.last, let from = tap.mData?.assumingMemoryBound(to: Float.self), tap.mNumberChannels > 0 else { return }
            let channels = Int(tap.mNumberChannels), frames = Int(tap.mDataByteSize) / 4 / channels, gain = meter.pointee.gain
            var peakIn: Float = 0, peakOut: Float = 0, base = 0
            for o in outs {
                let n = Int(o.mNumberChannels)
                guard n > 0, let to = o.mData?.assumingMemoryBound(to: Float.self) else { continue }
                for f in 0..<min(frames, Int(o.mDataByteSize) / 4 / n) {
                    for c in 0..<n where base + c < 2 {
                        let x = from[f * channels + min(base + c, channels - 1)], y = Gain.apply(x, gain)
                        peakIn = max(peakIn, abs(x)); peakOut = max(peakOut, abs(y))
                        if mute { to[f * n + c] = y }
                    }
                }
                base += n
            }
            if peakIn > 0 { meter.pointee.heard = true }
            meter.pointee.input = peakIn
            meter.pointee.output = mute ? peakOut : 0
        }, "ligar o booster")
        try Booster.ok(AudioDeviceStart(aggregate, proc), "ligar o booster")
        muted = mute
    }

    func stop() {
        if let p = proc { AudioDeviceStop(aggregate, p); AudioDeviceDestroyIOProcID(aggregate, p) }
        if aggregate != 0 { AudioHardwareDestroyAggregateDevice(aggregate) }
        if tap != 0, #available(macOS 14.2, *) { AudioHardwareDestroyProcessTap(tap) }
        proc = nil; aggregate = 0; tap = 0; muted = false
    }

    var running: Bool { muted }

    private static func ok(_ r: OSStatus, _ what: String) throws { if r != noErr { throw Fail("Não consegui \(what) (código \(r)).") } }
    private static func global(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
    static func defaultOutput() -> AudioObjectID {
        var id: AudioObjectID = 0, size = UInt32(MemoryLayout<AudioObjectID>.size), address = global(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return id
    }
    static func text(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String {
        var value: Unmanaged<CFString>?, size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size), address = global(selector)
        AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value)
        return value?.takeRetainedValue() as String? ?? ""
    }
}
