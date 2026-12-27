import Foundation

public enum EasySetupGenerator {
    private static let budsPrefix = Data(hexString: "42098102141503210109") ?? Data()
    private static let budsSuffix = Data(hexString: "063C948E00000000C700") ?? Data()
    private static let watchPrefix = Data(hexString: "010002000101FF000043") ?? Data()

    public static let genuineBuds: [(id: String, name: String)] = [
        ("EE7A0C", "Fallback Buds"),
        ("9D1700", "Fallback Dots"),
        ("39EA48", "Light Purple Buds2"),
        ("A7C62C", "Bluish Silver Buds2"),
        ("850116", "Black Buds Live"),
        ("3D8F41", "Gray & Black Buds2"),
        ("3B6D02", "Bluish Chrome Buds2"),
        ("AE063C", "Gray Beige Buds2"),
        ("B8B905", "Pure White Buds"),
        ("EAAA17", "Pure White Buds2"),
        ("D30704", "Black Buds"),
        ("9DB006", "French Flag Buds"),
        ("101F1A", "Dark Purple Buds Live"),
        ("859608", "Dark Blue Buds"),
        ("8E4503", "Pink Buds"),
        ("2C6740", "White & Black Buds2"),
        ("3F6718", "Bronze Buds Live"),
        ("42C519", "Red Buds Live"),
        ("AE073A", "Black & White Buds2"),
        ("011716", "Sleek Black Buds2")
    ]

    public static let genuineWatches: [(id: String, name: String)] = [
        ("1A", "Fallback Watch"),
        ("01", "White Watch4 Classic 44mm"),
        ("02", "Black Watch4 Classic 40mm"),
        ("03", "White Watch4 Classic 40mm"),
        ("04", "Black Watch4 44mm"),
        ("05", "Silver Watch4 44mm"),
        ("06", "Green Watch4 44mm"),
        ("07", "Black Watch4 40mm"),
        ("08", "White Watch4 40mm"),
        ("09", "Gold Watch4 40mm"),
        ("0A", "French Watch4"),
        ("0B", "French Watch4 Classic"),
        ("0C", "Fox Watch5 44mm"),
        ("11", "Black Watch5 44mm"),
        ("12", "Sapphire Watch5 44mm"),
        ("13", "Purpleish Watch5 40mm"),
        ("14", "Gold Watch5 40mm"),
        ("15", "Black Watch5 Pro 45mm"),
        ("16", "Gray Watch5 Pro 45mm"),
        ("17", "White Watch5 44mm"),
        ("18", "White & Black Watch5"),
        ("1B", "Black Watch6 Pink 40mm"),
        ("1C", "Gold Watch6 Gold 40mm"),
        ("1D", "Silver Watch6 Cyan 44mm"),
        ("1E", "Black Watch6 Classic 43mm"),
        ("20", "Green Watch6 Classic 43mm")
    ]

    public static func buds() -> [AdvertisementSet] {
        genuineBuds.map { item in
            let idx = item.id.index(item.id.startIndex, offsetBy: 4)
            let midHex = String(item.id[..<idx]) + "01" + String(item.id[idx...])
            let fullPayload = budsPrefix + (Data(hexString: midHex) ?? Data()) + budsSuffix
            let mfg = ManufacturerSpecificData(manufacturerID: BleManufacturerID.samsung.rawValue, payload: fullPayload)
            let scanMfg = ManufacturerSpecificData(
                manufacturerID: BleManufacturerID.samsung.rawValue,
                payload: Data(repeating: 0x00, count: 14)
            )
            return AdvertisementSet(
                title: item.name,
                target: .samsung,
                type: .easySetupBuds,
                range: .close,
                payload: BleAdvertisePayload(
                    manufacturerData: [mfg],
                    scanResponseManufacturerData: [scanMfg]
                )
            )
        }
    }

    public static func watches() -> [AdvertisementSet] {
        genuineWatches.map { item in
            let fullPayload = watchPrefix + (Data(hexString: item.id) ?? Data())
            let mfg = ManufacturerSpecificData(manufacturerID: BleManufacturerID.samsung.rawValue, payload: fullPayload)
            return AdvertisementSet(
                title: item.name,
                target: .samsung,
                type: .easySetupWatch,
                range: .close,
                payload: BleAdvertisePayload(manufacturerData: [mfg])
            )
        }
    }
}
