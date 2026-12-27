import Foundation

public struct DissectedADField: Identifiable, Hashable {
    public let id = UUID()
    public let offset: Int
    public let length: Int
    public let adType: UInt8
    public let adTypeName: String
    public let rawValue: Data
    public let summary: String
}

public struct DetectedSpamSignature: Identifiable, Hashable {
    public let id = UUID()
    public let protocolName: String
    public let target: AdvertisementTarget
    public let detail: String
    public let confidence: Double
}

public enum BlePacketDissector {
    public static func dissect(adFrame: Data) -> [DissectedADField] {
        var fields: [DissectedADField] = []
        var cursor = 0
        let bytes = [UInt8](adFrame)

        while cursor < bytes.count {
            let len = Int(bytes[cursor])
            if len == 0 { break }
            let end = min(cursor + 1 + len, bytes.count)
            guard cursor + 1 < end else { break }

            let adType = bytes[cursor + 1]
            let valueStart = cursor + 2
            let valueData = valueStart < end ? Data(bytes[valueStart..<end]) : Data()
            let (typeName, summary) = describeField(adType: adType, value: valueData)

            fields.append(
                DissectedADField(
                    offset: cursor,
                    length: len,
                    adType: adType,
                    adTypeName: typeName,
                    rawValue: valueData,
                    summary: summary
                )
            )
            cursor = end
        }
        return fields
    }

    private static func describeField(adType: UInt8, value: Data) -> (String, String) {
        switch adType {
        case 0x01:
            let flags = value.first.map { String(format: "0x%02X", $0) } ?? "—"
            return ("Flags", "LE Discoverable Flags (\(flags))")
        case 0x08, 0x09:
            let name = String(data: value, encoding: .utf8) ?? value.hexString(separatedBy: " ")
            return ("Local Name", "\"\(name)\"")
        case 0x0A:
            let dbm = value.first.map { Int(Int8(bitPattern: $0)) } ?? 0
            return ("TX Power", "\(dbm) dBm")
        case 0x16:
            guard value.count >= 2 else {
                return ("Service Data (16-bit)", value.hexString(separatedBy: " "))
            }
            let uuid = UInt16(value[0]) | (UInt16(value[1]) << 8)
            let payload = value.dropFirst(2)
            let label = uuid == 0xFE2C ? "Google Fast Pair (0xFE2C)" : String(format: "UUID 0x%04X", uuid)
            return ("Service Data", "\(label) • \(payload.hexString(separatedBy: " "))")
        case 0xFF:
            guard value.count >= 2 else {
                return ("Manufacturer Data", value.hexString(separatedBy: " "))
            }
            let companyID = UInt16(value[0]) | (UInt16(value[1]) << 8)
            let payload = value.dropFirst(2)
            let companyName: String
            switch companyID {
            case 0x004C: companyName = "Apple (0x004C)"
            case 0x0006: companyName = "Microsoft (0x0006)"
            case 0x0075: companyName = "Samsung (0x0075)"
            case 0x00FF: companyName = "Typo / Lovespouse (0x00FF)"
            default: companyName = String(format: "Company 0x%04X", companyID)
            }
            return ("Manufacturer Data", "\(companyName) • \(payload.hexString(separatedBy: " "))")
        default:
            return (String(format: "AD 0x%02X", adType), value.hexString(separatedBy: " "))
        }
    }

    /// Classifies incoming CoreBluetooth advertisement dictionaries or raw manufacturer/service data.
    public static func classify(
        manufacturerData: Data?,
        serviceData: [UInt16: Data],
        localName: String?
    ) -> DetectedSpamSignature? {
        if let mfg = manufacturerData, mfg.count >= 3 {
            let companyID = UInt16(mfg[mfg.startIndex]) | (UInt16(mfg[mfg.startIndex + 1]) << 8)
            let body = Data(mfg.dropFirst(2))

            switch companyID {
            case BleManufacturerID.apple.rawValue:
                if let typeByte = body.first {
                    if typeByte == 0x0F && body.count >= 4 {
                        let actionHex = String(format: "%02X", body[3])
                        let actionName = ContinuityGenerator.nearbyActions[actionHex] ?? "Action 0x\(actionHex)"
                        let isCrash = body.count >= 13 && body[7] == 0x00 && body[8] == 0x00 && body[9] == 0x10
                        return DetectedSpamSignature(
                            protocolName: isCrash ? "Continuity iOS 17 Crash" : "Continuity Nearby Action",
                            target: .iOS,
                            detail: actionName,
                            confidence: isCrash ? 0.99 : 0.92
                        )
                    } else if typeByte == 0x07 && body.count >= 5 {
                        let prefix = body[2]
                        let modelHex = String(format: "%02X%02X", body[3], body[4])
                        let modelName = ContinuityGenerator.deviceModels[modelHex]
                            ?? ContinuityGenerator.airtagModels[modelHex]
                            ?? "Apple Device (\(modelHex))"
                        let kind = prefix == 0x05 ? "New AirTag" : "Proximity Pair"
                        return DetectedSpamSignature(
                            protocolName: "Continuity \(kind)",
                            target: .iOS,
                            detail: modelName,
                            confidence: 0.95
                        )
                    }
                }
            case BleManufacturerID.microsoft.rawValue:
                if body.starts(with: [0x03, 0x00, 0x80]) {
                    let name = String(data: body.dropFirst(3), encoding: .utf8) ?? "Swift Pair Device"
                    return DetectedSpamSignature(
                        protocolName: "Microsoft Swift Pair",
                        target: .windows,
                        detail: name,
                        confidence: 0.97
                    )
                }
            case BleManufacturerID.samsung.rawValue:
                if body.starts(with: [0x42, 0x09, 0x81, 0x02]) {
                    return DetectedSpamSignature(
                        protocolName: "Samsung Easy Setup Buds",
                        target: .samsung,
                        detail: "Galaxy Buds Pair Frame",
                        confidence: 0.96
                    )
                } else if body.starts(with: [0x01, 0x00, 0x02, 0x00]) {
                    return DetectedSpamSignature(
                        protocolName: "Samsung Easy Setup Watch",
                        target: .samsung,
                        detail: "Galaxy Watch Pair Frame",
                        confidence: 0.96
                    )
                }
            case BleManufacturerID.typoProducts.rawValue:
                if body.starts(with: [0xFF, 0xFF, 0x00, 0x6D, 0xB6, 0x43]) {
                    return DetectedSpamSignature(
                        protocolName: "Lovespouse BLE Command",
                        target: .lovespouse,
                        detail: body.hexString(separatedBy: " "),
                        confidence: 0.99
                    )
                }
            default:
                break
            }
        }

        if let fpData = serviceData[0xFE2C], fpData.count == 3 {
            let modelHex = fpData.hexString()
            return DetectedSpamSignature(
                protocolName: "Google Fast Pair",
                target: .android,
                detail: "Model ID 0x\(modelHex)",
                confidence: 0.94
            )
        }

        if let name = localName, name.lowercased().contains("flipper") {
            return DetectedSpamSignature(
                protocolName: "Flipper Zero Beacon",
                target: .custom,
                detail: name,
                confidence: 0.85
            )
        }

        return nil
    }

    /// Exports a collection as Flipper Zero / ESP32-ready JSON or raw hex lines.
    public static func exportCollectionHex(_ collection: AdvertisementCollection) -> String {
        var lines: [String] = [
            "# Bluetooth LE Spam iOS Export",
            "# Collection: \(collection.title)",
            "# Count: \(collection.sets.count)",
            ""
        ]
        for set in collection.sets {
            lines.append("# [\(set.type.rawValue)] \(set.title)")
            lines.append(set.payload.encodedADFrame().hexString())
        }
        return lines.joined(separator: "\n")
    }
}
