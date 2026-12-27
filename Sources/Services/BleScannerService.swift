import CoreBluetooth
import Foundation
import Observation

public struct ScannedThreatPacket: Identifiable, Hashable {
    public let id: UUID
    public let peripheralID: UUID
    public var deviceName: String
    public var rssi: Int
    public var rssiHistory: [Int]
    public var signature: DetectedSpamSignature
    public var rawManufacturerData: Data?
    public var rawServiceData: [UInt16: Data]
    public var packetCount: Int
    public var firstSeen: Date
    public var lastSeen: Date

    public var estimatedDistanceMeters: Double {
        let txPower = -59.0
        let ratio = (txPower - Double(rssi)) / 20.0
        return pow(10.0, ratio)
    }

    public var packetsPerSecond: Double {
        let span = max(lastSeen.timeIntervalSince(firstSeen), 1.0)
        return Double(packetCount) / span
    }
}

@Observable
public final class BleScannerService: NSObject {
    public private(set) var isScanning = false
    public private(set) var bluetoothState: CBManagerState = .unknown
    public private(set) var detectedThreats: [ScannedThreatPacket] = []
    public private(set) var totalPacketsObserved: Int = 0
    public private(set) var rawPacketsPerSecond: Int = 0

    private var centralManager: CBCentralManager!
    private var threatMap: [UUID: ScannedThreatPacket] = [:]
    private var windowPacketCounter = 0
    private var metricsTimer: Timer?
    private let packetLifetimeSeconds: TimeInterval = 12.0

    public override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: .main)
    }

    public func startScanning() {
        guard centralManager.state == .poweredOn else { return }
        isScanning = true
        centralManager.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        startMetricsTimer()
    }

    public func stopScanning() {
        isScanning = false
        centralManager.stopScan()
        metricsTimer?.invalidate()
        metricsTimer = nil
    }

    public func clearHistory() {
        threatMap.removeAll()
        detectedThreats = []
        totalPacketsObserved = 0
        rawPacketsPerSecond = 0
    }

    public func exportLogJSON() -> String {
        struct ExportRow: Codable {
            let id: String
            let protocolName: String
            let target: String
            let detail: String
            let rssi: Int
            let packetCount: Int
            let manufacturerHex: String?
            let lastSeen: String
        }
        let iso = ISO8601DateFormatter()
        let rows = detectedThreats.map {
            ExportRow(
                id: $0.peripheralID.uuidString,
                protocolName: $0.signature.protocolName,
                target: $0.signature.target.rawValue,
                detail: $0.signature.detail,
                rssi: $0.rssi,
                packetCount: $0.packetCount,
                manufacturerHex: $0.rawManufacturerData?.hexString(),
                lastSeen: iso.string(from: $0.lastSeen)
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(rows), let str = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return str
    }

    private func startMetricsTimer() {
        metricsTimer?.invalidate()
        metricsTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.rawPacketsPerSecond = self.windowPacketCounter
            self.windowPacketCounter = 0
            let cutoff = Date().addingTimeInterval(-self.packetLifetimeSeconds)
            self.threatMap = self.threatMap.filter { $0.value.lastSeen >= cutoff }
            self.syncSortedThreats()
        }
    }

    private func syncSortedThreats() {
        detectedThreats = threatMap.values.sorted {
            if $0.rssi != $1.rssi { return $0.rssi > $1.rssi }
            return $0.lastSeen > $1.lastSeen
        }
    }
}

extension BleScannerService: CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothState = central.state
        if central.state != .poweredOn && isScanning {
            stopScanning()
        }
    }

    public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let rssiValue = RSSI.intValue
        guard rssiValue < 0 && rssiValue > -115 else { return }

        totalPacketsObserved += 1
        windowPacketCounter += 1

        let mfgData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        let localName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        var svcMap: [UInt16: Data] = [:]
        if let rawSvc = advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data] {
            for (uuid, data) in rawSvc {
                if uuid.data.count == 2 {
                    let id16 = UInt16(uuid.data[0]) | (UInt16(uuid.data[1]) << 8)
                    svcMap[id16] = data
                }
            }
        }

        guard let sig = BlePacketDissector.classify(
            manufacturerData: mfgData,
            serviceData: svcMap,
            localName: localName
        ) else {
            return
        }

        let now = Date()
        if var existing = threatMap[peripheral.identifier] {
            existing.rssi = rssiValue
            existing.rssiHistory = (existing.rssiHistory + [rssiValue]).suffix(30)
            existing.packetCount += 1
            existing.lastSeen = now
            existing.rawManufacturerData = mfgData ?? existing.rawManufacturerData
            if !svcMap.isEmpty { existing.rawServiceData = svcMap }
            threatMap[peripheral.identifier] = existing
        } else {
            threatMap[peripheral.identifier] = ScannedThreatPacket(
                id: peripheral.identifier,
                peripheralID: peripheral.identifier,
                deviceName: localName ?? peripheral.name ?? "Unknown BLE",
                rssi: rssiValue,
                rssiHistory: [rssiValue],
                signature: sig,
                rawManufacturerData: mfgData,
                rawServiceData: svcMap,
                packetCount: 1,
                firstSeen: now,
                lastSeen: now
            )
        }
        syncSortedThreats()
    }
}
