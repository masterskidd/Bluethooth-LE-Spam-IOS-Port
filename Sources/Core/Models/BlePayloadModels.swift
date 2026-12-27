import Foundation
import SwiftData

public enum AdvertisementTarget: String, Codable, CaseIterable, Identifiable {
    case iOS = "iOS"
    case android = "Android"
    case windows = "Windows"
    case samsung = "Samsung"
    case lovespouse = "Lovespouse"
    case custom = "Custom"

    public var id: String { rawValue }

    public var symbolName: String {
        switch self {
        case .iOS: return "apple.logo"
        case .android: return "candybarphone"
        case .windows: return "desktopcomputer"
        case .samsung: return "earbuds"
        case .lovespouse: return "wave.3.right"
        case .custom: return "wrench.and.screwdriver"
        }
    }
}

public enum AdvertisementSetType: String, Codable, CaseIterable, Identifiable {
    case continuityActionModals = "Continuity Action Modals"
    case continuityIos17Crash = "Continuity iOS 17 Crash"
    case continuityNewAirtag = "Continuity New AirTag"
    case continuityNewDevice = "Continuity New Device"
    case continuityNotYourDevice = "Continuity Not Your Device"
    case fastPairDevices = "Fast Pair Devices"
    case fastPairDebug = "Fast Pair Debug"
    case fastPairNonProduction = "Fast Pair Non-Production"
    case fastPairPhoneSetup = "Fast Pair Phone Setup"
    case swiftPair = "Microsoft Swift Pair"
    case easySetupBuds = "Samsung Easy Setup Buds"
    case easySetupWatch = "Samsung Easy Setup Watch"
    case lovespousePlay = "Lovespouse Play"
    case lovespouseStop = "Lovespouse Stop"
    case custom = "Custom Raw AD"

    public var id: String { rawValue }

    public var target: AdvertisementTarget {
        switch self {
        case .continuityActionModals, .continuityIos17Crash, .continuityNewAirtag,
             .continuityNewDevice, .continuityNotYourDevice:
            return .iOS
        case .fastPairDevices, .fastPairDebug, .fastPairNonProduction, .fastPairPhoneSetup:
            return .android
        case .swiftPair:
            return .windows
        case .easySetupBuds, .easySetupWatch:
            return .samsung
        case .lovespousePlay, .lovespouseStop:
            return .lovespouse
        case .custom:
            return .custom
        }
    }
}

public enum AdvertisementRange: String, Codable, CaseIterable {
    case close = "Close"
    case medium = "Medium"
    case far = "Far"
    case unknown = "Unknown"
}

public enum BleManufacturerID: UInt16 {
    case microsoft = 0x0006
    case apple = 0x004C
    case samsung = 0x0075
    case typoProducts = 0x00FF
}

public struct ManufacturerSpecificData: Codable, Hashable {
    public var manufacturerID: UInt16
    public var payload: Data

    public init(manufacturerID: UInt16, payload: Data) {
        self.manufacturerID = manufacturerID
        self.payload = payload
    }
}

public struct ServiceDataPayload: Codable, Hashable {
    public var serviceUUID16: UInt16
    public var payload: Data

    public init(serviceUUID16: UInt16, payload: Data) {
        self.serviceUUID16 = serviceUUID16
        self.payload = payload
    }
}

public struct BleAdvertisePayload: Codable, Hashable {
    public var includeDeviceName: Bool
    public var localName: String?
    public var includeTxPower: Bool
    public var manufacturerData: [ManufacturerSpecificData]
    public var serviceData: [ServiceDataPayload]
    public var scanResponseManufacturerData: [ManufacturerSpecificData]

    public init(
        includeDeviceName: Bool = false,
        localName: String? = nil,
        includeTxPower: Bool = false,
        manufacturerData: [ManufacturerSpecificData] = [],
        serviceData: [ServiceDataPayload] = [],
        scanResponseManufacturerData: [ManufacturerSpecificData] = []
    ) {
        self.includeDeviceName = includeDeviceName
        self.localName = localName
        self.includeTxPower = includeTxPower
        self.manufacturerData = manufacturerData
        self.serviceData = serviceData
        self.scanResponseManufacturerData = scanResponseManufacturerData
    }

    /// Encodes the complete legacy BLE Advertising Data (AD) frame (max 31 bytes).
    public func encodedADFrame() -> Data {
        var frame = Data()
        // Flags AD (0x01): LE General Discoverable + BR/EDR Not Supported (0x06)
        frame.append(contentsOf: [0x02, 0x01, 0x06])

        if includeTxPower {
            frame.append(contentsOf: [0x02, 0x0A, 0x00])
        }

        if includeDeviceName, let name = localName, let nameData = name.data(using: .utf8), !nameData.isEmpty {
            let len = UInt8(min(nameData.count + 1, 29))
            frame.append(len)
            frame.append(0x09) // Complete Local Name
            frame.append(nameData.prefix(Int(len) - 1))
        }

        for mfg in manufacturerData {
            let totalLen = 1 + 2 + mfg.payload.count
            guard totalLen <= 255 else { continue }
            frame.append(UInt8(totalLen))
            frame.append(0xFF) // Manufacturer Specific Data
            frame.append(UInt8(mfg.manufacturerID & 0xFF))
            frame.append(UInt8((mfg.manufacturerID >> 8) & 0xFF))
            frame.append(mfg.payload)
        }

        for svc in serviceData {
            let totalLen = 1 + 2 + svc.payload.count
            guard totalLen <= 255 else { continue }
            frame.append(UInt8(totalLen))
            frame.append(0x16) // Service Data - 16-bit UUID
            frame.append(UInt8(svc.serviceUUID16 & 0xFF))
            frame.append(UInt8((svc.serviceUUID16 >> 8) & 0xFF))
            frame.append(svc.payload)
        }

        return frame
    }
}

public struct AdvertisementSet: Identifiable, Codable, Hashable {
    public var id: UUID
    public var title: String
    public var target: AdvertisementTarget
    public var type: AdvertisementSetType
    public var range: AdvertisementRange
    public var txPowerDbm: Int8
    public var intervalMs: Int
    public var payload: BleAdvertisePayload

    public init(
        id: UUID = UUID(),
        title: String,
        target: AdvertisementTarget,
        type: AdvertisementSetType,
        range: AdvertisementRange = .close,
        txPowerDbm: Int8 = 9,
        intervalMs: Int = 20,
        payload: BleAdvertisePayload
    ) {
        self.id = id
        self.title = title
        self.target = target
        self.type = type
        self.range = range
        self.txPowerDbm = txPowerDbm
        self.intervalMs = intervalMs
        self.payload = payload
    }

    public var rawFrameHex: String {
        payload.encodedADFrame().hexString(separatedBy: " ")
    }
}

public struct AdvertisementCollection: Identifiable, Codable, Hashable {
    public var id: UUID
    public var title: String
    public var subtitle: String
    public var sets: [AdvertisementSet]
    public var isBuiltIn: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String = "",
        sets: [AdvertisementSet],
        isBuiltIn: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.sets = sets
        self.isBuiltIn = isBuiltIn
    }
}

@Model
public final class PersistedCollection {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var subtitle: String
    public var encodedSets: Data
    public var createdAt: Date

    public init(id: UUID = UUID(), title: String, subtitle: String, sets: [AdvertisementSet]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.encodedSets = (try? JSONEncoder().encode(sets)) ?? Data()
        self.createdAt = Date()
    }

    public func decodedSets() -> [AdvertisementSet] {
        (try? JSONDecoder().decode([AdvertisementSet].self, from: encodedSets)) ?? []
    }
}
