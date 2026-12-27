import Foundation

public enum FastPairGenerator {
    public static let serviceUUID16: UInt16 = 0xFE2C

    public static let debugDevices: [(id: String, name: String)] = [
        ("D99CA1", "Flipper Zero"),
        ("77FF67", "Free Robux"),
        ("AA187F", "Free VBucks"),
        ("DCE9EA", "Rickroll"),
        ("87B25F", "Animated Rickroll"),
        ("F38C02", "Boykisser"),
        ("1448C9", "BLM"),
        ("D5AB33", "Xtreme"),
        ("0C0B67", "Xtreme Cta"),
        ("13B39D", "Talking Sasquach"),
        ("AA1FE1", "ClownMaster"),
        ("7C6CDB", "Obama"),
        ("005EF9", "Ryanair"),
        ("E2106F", "FBI"),
        ("B37A62", "Tesla")
    ]

    public static let nonProductionDevices: [(id: String, name: String)] = [
        ("000007", "Android Auto"),
        ("070000", "Android Auto 2"),
        ("00000A", "Anti-Spoof Test"),
        ("0A0000", "Anti-Spoof Test 2"),
        ("000047", "Arduino 101"),
        ("470000", "Arduino 101 2"),
        ("1E89A7", "ATS2833_EVB"),
        ("0001F0", "Bisto CSR8670 Dev Board"),
        ("01E5CE", "BLE-Phone"),
        ("000048", "Fast Pair Headphones"),
        ("480000", "Fast Pair Headphones 2"),
        ("000049", "Fast Pair Headphones 3"),
        ("490000", "Fast Pair Headphones 4"),
        ("000008", "Foocorp Foophones"),
        ("080000", "Foocorp Foophones 2"),
        ("0200F0", "Goodyear"),
        ("F00002", "Goodyear 2"),
        ("00000B", "Google Gphones"),
        ("0B0000", "Google Gphones 2"),
        ("0C0000", "Google Gphones 3"),
        ("001000", "LG HBS1110"),
        ("00B727", "Smart Controller 1"),
        ("00F7D4", "Smart Setup"),
        ("F00400", "T10"),
        ("00000D", "Test 00000D"),
        ("000035", "Test 000035"),
        ("350000", "Test 000035 2"),
        ("000009", "Test Android TV"),
        ("090000", "Test Android TV 2")
    ]

    public static let phoneSetupDevices: [(id: String, name: String)] = [
        ("00000C", "Google Gphones Transfer"),
        ("0577B1", "Galaxy S23 Ultra"),
        ("05A9BC", "Galaxy S20+"),
        ("B03C3D", "Galaxy S21+ 5G"),
        ("FB5DB0", "Galaxy S21 Ultra 5G"),
        ("8018AF", "Galaxy A34 5G"),
        ("362AC3", "Galaxy A14 5G"),
        ("6093A4", "Galaxy A24 5G"),
        ("56488E", "Galaxy M34 5G")
    ]

    public static func devices() -> [AdvertisementSet] {
        buildSets(from: FastPairDeviceCatalog.devices, type: .fastPairDevices)
    }

    public static func debug() -> [AdvertisementSet] {
        buildSets(from: debugDevices, type: .fastPairDebug)
    }

    public static func nonProduction() -> [AdvertisementSet] {
        buildSets(from: nonProductionDevices, type: .fastPairNonProduction)
    }

    public static func phoneSetup() -> [AdvertisementSet] {
        buildSets(from: phoneSetupDevices, type: .fastPairPhoneSetup)
    }

    private static func buildSets(from items: [(id: String, name: String)], type: AdvertisementSetType) -> [AdvertisementSet] {
        items.map { item in
            let svc = ServiceDataPayload(serviceUUID16: serviceUUID16, payload: Data(hexString: item.id) ?? Data())
            return AdvertisementSet(
                title: item.name,
                target: .android,
                type: type,
                range: .close,
                payload: BleAdvertisePayload(includeTxPower: true, serviceData: [svc])
            )
        }
    }
}
