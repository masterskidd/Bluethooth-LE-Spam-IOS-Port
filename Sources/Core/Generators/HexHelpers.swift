import Foundation

public extension Data {
    init?(hexString: String) {
        let cleaned = hexString
            .replacingOccurrences(of: "0x", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: ":", with: "")
        guard cleaned.count % 2 == 0 else { return nil }
        var data = Data(capacity: cleaned.count / 2)
        var index = cleaned.startIndex
        while index < cleaned.endIndex {
            let nextIndex = cleaned.index(index, offsetBy: 2)
            guard let byte = UInt8(cleaned[index..<nextIndex], radix: 16) else {
                return nil
            }
            data.append(byte)
            index = nextIndex
        }
        self = data
    }

    func hexString(separatedBy separator: String = "") -> String {
        map { String(format: "%02X", $0) }.joined(separator: separator)
    }
}

public enum ContinuityRandomizer {
    public static func randomBytes(count: Int) -> Data {
        Data((0..<count).map { _ in UInt8.random(in: 0...255) })
    }

    public static func randomBudsBatteryByte() -> UInt8 {
        let high = UInt8.random(in: 0...9) << 4
        let low = UInt8.random(in: 0...9)
        return high | low
    }

    public static func randomChargingCaseBatteryByte() -> UInt8 {
        let high = UInt8.random(in: 0...7) << 4
        let low = UInt8.random(in: 0...9)
        return high | low
    }

    public static func randomLidOpenCounter() -> UInt8 {
        UInt8.random(in: 0...255)
    }
}
