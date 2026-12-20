import Foundation

/// The two synthesized sounds of the Windows app (src/platform/audio_player.cpp), sample for sample.
enum Tones {
    static func gentleChime() -> Data {
        wav(seconds: 0.90) { t in
            let w = 2 * Double.pi
            let note1 = sin(w * 587.33 * t) * 0.72 + sin(w * 1174.66 * t) * 0.14
            let env1 = t < 0.015 ? t / 0.015 : exp(-4.8 * (t - 0.015))
            let t2 = t - 0.19
            var note2 = 0.0, env2 = 0.0
            if t2 > 0 {
                note2 = sin(w * 880.00 * t2) * 0.68 + sin(w * 1760.00 * t2) * 0.12
                env2 = t2 < 0.015 ? t2 / 0.015 : exp(-4.4 * (t2 - 0.015))
            }
            return (note1 * env1 * 0.55 + note2 * env2 * 0.60) * 0.35
        }
    }

    static func warmBell() -> Data {
        wav(seconds: 1.45) { t in
            let w = 2 * Double.pi
            let env = t < 0.02 ? t / 0.02 : exp(-2.9 * (t - 0.02))
            let tone = sin(w * 392.00 * t) * 0.65 + sin(w * 587.33 * t) * 0.25 + sin(w * 783.99 * t) * 0.15
            return tone * env * 0.36
        }
    }

    /// 16 bit mono PCM.
    private static func wav(seconds: Double, _ sample: (Double) -> Double) -> Data {
        let rate: UInt32 = 44100
        let count = UInt32(Double(rate) * seconds)
        var data = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
        func tag(_ s: String) { data.append(contentsOf: s.utf8) }
        tag("RIFF"); u32(36 + count * 2); tag("WAVE")
        tag("fmt "); u32(16); u16(1); u16(1); u32(rate); u32(rate * 2); u16(2); u16(16)
        tag("data"); u32(count * 2)
        for i in 0..<count {
            let v = max(-32768, min(32767, sample(Double(i) / Double(rate)) * 32767))
            u16(UInt16(bitPattern: Int16(v)))
        }
        return data
    }
}
