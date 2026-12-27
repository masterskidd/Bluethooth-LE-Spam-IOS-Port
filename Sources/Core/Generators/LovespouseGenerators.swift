import Foundation

public enum LovespouseGenerator {
    private static let prefix = "FFFF006DB643CE97FE427C"
    private static let suffix = "03038FAE"

    public static let plays: [(code: String, name: String)] = [
        ("E49C6C", "Classic 1"),
        ("E7075E", "Classic 2"),
        ("E68E4F", "Classic 3"),
        ("E1313B", "Classic 4"),
        ("E0B82A", "Classic 5"),
        ("E32318", "Classic 6"),
        ("E2AA09", "Classic 7"),
        ("ED5DF1", "Classic 8"),
        ("ECD4E0", "Classic 9"),
        ("D41F5D", "Independent 1-1"),
        ("D7846F", "Independent 1-2"),
        ("D60D7E", "Independent 1-3"),
        ("D1B20A", "Independent 1-4"),
        ("D0B31B", "Independent 1-5"),
        ("D3A029", "Independent 1-6"),
        ("D22938", "Independent 1-7"),
        ("DDDEC0", "Independent 1-8"),
        ("DC57D1", "Independent 1-9"),
        ("A4982E", "Independent 2-1"),
        ("A7031C", "Independent 2-2"),
        ("A68A0D", "Independent 2-3"),
        ("A13579", "Independent 2-4"),
        ("A0BC68", "Independent 2-5"),
        ("A3275A", "Independent 2-6"),
        ("A2AE4B", "Independent 2-7"),
        ("AD59B3", "Independent 2-8"),
        ("ACD0A2", "Independent 2-9")
    ]

    public static let stops: [(code: String, name: String)] = [
        ("E5157D", "Classic Stop"),
        ("D5964C", "Independent 1 Stop"),
        ("A5113F", "Independent 2 Stop")
    ]

    public static func playSets() -> [AdvertisementSet] {
        buildSets(from: plays, type: .lovespousePlay)
    }

    public static func stopSets() -> [AdvertisementSet] {
        buildSets(from: stops, type: .lovespouseStop)
    }

    private static func buildSets(from items: [(code: String, name: String)], type: AdvertisementSetType) -> [AdvertisementSet] {
        items.map { item in
            let payload = Data(hexString: prefix + item.code + suffix) ?? Data()
            let mfg = ManufacturerSpecificData(manufacturerID: BleManufacturerID.typoProducts.rawValue, payload: payload)
            return AdvertisementSet(
                title: item.name,
                target: .lovespouse,
                type: type,
                range: .far,
                payload: BleAdvertisePayload(manufacturerData: [mfg])
            )
        }
    }
}
