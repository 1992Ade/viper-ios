// Port of viper/ViperParamPayload.kt and the ParamValue type of
// viper/ViperTransport.kt (ViPER4Android).

import Foundation

enum ParamValue: Equatable {
    case bool(Bool, index: Int = -1)
    case int(Int, index: Int = -1)
    case float(Float, index: Int = -1)
    case ints([Int], index: Int = -1)
    case floats([Float], index: Int = -1)
    case bytes([UInt8], index: Int = -1)

    var index: Int {
        switch self {
        case let .bool(_, i), let .int(_, i), let .float(_, i),
             let .ints(_, i), let .floats(_, i), let .bytes(_, i):
            return i
        }
    }
}

enum ViperParamPayload {
    private static let typeBool: UInt32 = 1
    private static let typeInt: UInt32 = 2
    private static let typeFloat: UInt32 = 3
    private static let typeFloatArray: UInt32 = 4
    private static let typeBytes: UInt32 = 5
    private static let typeIntArray: UInt32 = 6

    private static func header(_ type: UInt32, _ index: Int, _ count: Int, capacity: Int) -> [UInt8] {
        var out = [UInt8]()
        out.reserveCapacity(12 + capacity)
        out.appendLE(type)
        out.appendLE(Int32(truncatingIfNeeded: index))
        out.appendLE(UInt32(count))
        return out
    }

    static func bool(_ value: Bool, index: Int = -1) -> [UInt8] {
        var b = header(typeBool, index, 1, capacity: 1)
        b.append(value ? 1 : 0)
        return b
    }

    static func int(_ value: Int, index: Int = -1) -> [UInt8] {
        var b = header(typeInt, index, 1, capacity: 4)
        b.appendLE(Int32(truncatingIfNeeded: value))
        return b
    }

    static func float(_ value: Float, index: Int = -1) -> [UInt8] {
        var b = header(typeFloat, index, 1, capacity: 4)
        b.appendLE(value.bitPattern)
        return b
    }

    static func floatArray(_ values: [Float], index: Int = -1) -> [UInt8] {
        var b = header(typeFloatArray, index, values.count, capacity: values.count * 4)
        for v in values { b.appendLE(v.bitPattern) }
        return b
    }

    static func bytes(_ values: [UInt8], index: Int = -1) -> [UInt8] {
        var b = header(typeBytes, index, values.count, capacity: values.count)
        b.append(contentsOf: values)
        return b
    }

    static func intArray(_ values: [Int], index: Int = -1) -> [UInt8] {
        var b = header(typeIntArray, index, values.count, capacity: values.count * 4)
        for v in values { b.appendLE(Int32(truncatingIfNeeded: v)) }
        return b
    }

    static func encode(_ value: ParamValue) -> [UInt8] {
        switch value {
        case let .bool(v, i): return bool(v, index: i)
        case let .int(v, i): return int(v, index: i)
        case let .float(v, i): return float(v, index: i)
        case let .ints(v, i): return intArray(v, index: i)
        case let .floats(v, i): return floatArray(v, index: i)
        case let .bytes(v, i): return bytes(v, index: i)
        }
    }
}

extension Array where Element == UInt8 {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }
}
