// Port of utils/WavDecoder.kt (ViPER4Android).

import Foundation

struct DecodedWav: Equatable {
    let samples: [Float]
    let frameCount: Int
    let channels: Int
    let sampleRate: Int
}

enum WavDecoderError: LocalizedError {
    case invalid(String)
    var errorDescription: String? { if case let .invalid(m) = self { return m }; return nil }
}

enum WavDecoder {
    private static let formatPcm = 1
    private static let formatIeeeFloat = 3

    static func decode(_ data: Data) throws -> DecodedWav {
        let bytes = [UInt8](data)
        if bytes.count < 44 {
            throw WavDecoderError.invalid("WAV too small: \(bytes.count) bytes (need >= 44 for header)")
        }
        var pos = 0
        func u16(_ at: Int) -> Int { Int(bytes[at]) | Int(bytes[at + 1]) << 8 }
        func i32(_ at: Int) -> Int32 {
            Int32(bitPattern: UInt32(bytes[at]) | UInt32(bytes[at + 1]) << 8 |
                UInt32(bytes[at + 2]) << 16 | UInt32(bytes[at + 3]) << 24)
        }
        func readInt() -> Int32 { defer { pos += 4 }; return i32(pos) }

        if readInt() != 0x46464952 { throw WavDecoderError.invalid("Not a RIFF file") }
        _ = readInt()
        if readInt() != 0x45564157 { throw WavDecoderError.invalid("Not a WAVE file") }

        var formatCode = -1, channels = -1, sampleRate = -1, bitsPerSample = -1
        var dataOffset = -1, dataSize = -1

        while bytes.count - pos >= 8 {
            let chunkId = readInt()
            let chunkSize = Int(readInt())
            switch chunkId {
            case 0x20746D66: // fmt
                if chunkSize < 16 { throw WavDecoderError.invalid("fmt chunk too small: \(chunkSize)") }
                formatCode = u16(pos)
                channels = u16(pos + 2)
                sampleRate = Int(i32(pos + 4))
                bitsPerSample = u16(pos + 14)
                pos += chunkSize
            case 0x61746164: // data
                dataOffset = pos
                dataSize = chunkSize
                pos += chunkSize
            default:
                pos += chunkSize
            }
            if chunkSize & 1 == 1 && bytes.count - pos > 0 { pos += 1 }
            if formatCode != -1 && dataOffset != -1 { break }
        }

        if formatCode == -1 { throw WavDecoderError.invalid("WAV missing fmt chunk") }
        if dataOffset == -1 { throw WavDecoderError.invalid("WAV missing data chunk") }
        if !(1...2).contains(channels) {
            throw WavDecoderError.invalid("Unsupported channel count: \(channels) (expected 1 or 2)")
        }
        if formatCode != formatPcm && formatCode != formatIeeeFloat {
            throw WavDecoderError.invalid("Unsupported WAV format code: \(formatCode) (expected 1=PCM or 3=IEEE float)")
        }
        if formatCode == formatPcm && ![16, 24, 32].contains(bitsPerSample) {
            throw WavDecoderError.invalid("Unsupported PCM bit depth: \(bitsPerSample) (expected 16, 24, or 32)")
        }
        if formatCode == formatIeeeFloat && bitsPerSample != 32 {
            throw WavDecoderError.invalid("Unsupported float bit depth: \(bitsPerSample) (expected 32)")
        }

        let bytesPerSample = bitsPerSample / 8
        dataSize = min(dataSize, bytes.count - dataOffset)
        let totalSamples = dataSize / bytesPerSample
        let frameCount = totalSamples / channels
        if frameCount <= 0 { throw WavDecoderError.invalid("WAV has no frames") }

        var samples = [Float](repeating: 0, count: totalSamples)
        if formatCode == formatIeeeFloat {
            for i in 0..<totalSamples {
                samples[i] = Float(bitPattern: UInt32(bitPattern: i32(dataOffset + i * 4)))
            }
        } else if bitsPerSample == 16 {
            let scale: Float = 1.0 / 32768.0
            for i in 0..<totalSamples {
                samples[i] = Float(Int16(bitPattern: UInt16(u16(dataOffset + i * 2)))) * scale
            }
        } else if bitsPerSample == 24 {
            let scale: Float = 1.0 / Float(1 << 23)
            for i in 0..<totalSamples {
                let b0 = Int32(bytes[dataOffset + i * 3])
                let b1 = Int32(bytes[dataOffset + i * 3 + 1])
                let b2 = Int32(Int8(bitPattern: bytes[dataOffset + i * 3 + 2]))
                samples[i] = Float((b2 << 16) | (b1 << 8) | b0) * scale
            }
        } else {
            let scale: Float = 1.0 / Float(1 << 31)
            for i in 0..<totalSamples {
                samples[i] = Float(i32(dataOffset + i * 4)) * scale
            }
        }
        return DecodedWav(samples: samples, frameCount: frameCount, channels: channels, sampleRate: sampleRate)
    }
}
