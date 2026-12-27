import Foundation

public enum SwiftPairGenerator {
    public static let prependedBytes = Data(hexString: "030080") ?? Data([0x03, 0x00, 0x80])

    public static let defaultDeviceNames: [String] = (1...10).map { "Device \($0)" }

    public static func generate(deviceNames: [String] = defaultDeviceNames) -> [AdvertisementSet] {
        deviceNames.map { name in
            let nameBytes = name.data(using: .utf8) ?? Data()
            let mfg = ManufacturerSpecificData(
                manufacturerID: BleManufacturerID.microsoft.rawValue,
                payload: prependedBytes + nameBytes
            )
            return AdvertisementSet(
                title: name,
                target: .windows,
                type: .swiftPair,
                range: .close,
                payload: BleAdvertisePayload(manufacturerData: [mfg])
            )
        }
    }
}
