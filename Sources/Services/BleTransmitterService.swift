import CoreBluetooth
import Foundation
import Observation

public enum TransmitterBackendMode: String, CaseIterable, Identifiable, Codable {
    case coreBluetooth = "iOS CoreBluetooth"
    case externalBridgeWS = "ESP32 / Bridge (WebSocket)"
    case externalBridgeBLE = "ESP32 / Bridge (BLE UART)"

    public var id: String { rawValue }
}

@Observable
public final class BleTransmitterService: NSObject {
    public private(set) var isTransmitting = false
    public private(set) var currentSet: AdvertisementSet?
    public private(set) var packetsSent: Int = 0
    public private(set) var peripheralState: CBManagerState = .unknown
    public private(set) var statusMessage: String = "Idle"
    public var backendMode: TransmitterBackendMode = .coreBluetooth
    public var bridgeEndpointURL: String = "ws://192.168.4.1:81"
    public var intervalMs: Double = 100

    private var peripheralManager: CBPeripheralManager!
    private var centralBridgeManager: CBCentralManager?
    private var bridgePeripheral: CBPeripheral?
    private var bridgeRxCharacteristic: CBCharacteristic?
    private var webSocketTask: URLSessionWebSocketTask?
    private var transmitTimer: Timer?
    private var queue: [AdvertisementSet] = []
    private var queueIndex = 0

    // Nordic UART Service (NUS) UUIDs for ESP32 BLE Bridge
    private let nusServiceUUID = CBUUID(string: "6E400001-B5A3-F393-E0A9-E50E24DCCA9E")
    private let nusRxCharUUID = CBUUID(string: "6E400002-B5A3-F393-E0A9-E50E24DCCA9E")

    public override init() {
        super.init()
        peripheralManager = CBPeripheralManager(delegate: self, queue: .main)
    }

    public func start(sets: [AdvertisementSet]) {
        guard !sets.isEmpty else {
            statusMessage = "No advertisement sets selected"
            return
        }
        queue = sets
        queueIndex = 0
        isTransmitting = true

        if backendMode == .externalBridgeWS {
            connectWebSocketIfNeeded()
        } else if backendMode == .externalBridgeBLE {
            connectBLEBridgeIfNeeded()
        }

        scheduleNextTick()
    }

    public func stop() {
        isTransmitting = false
        transmitTimer?.invalidate()
        transmitTimer = nil
        peripheralManager.stopAdvertising()
        currentSet = nil
        statusMessage = "Stopped"
    }

    public func disconnectBridge() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        if let p = bridgePeripheral {
            centralBridgeManager?.cancelPeripheralConnection(p)
        }
        bridgePeripheral = nil
        bridgeRxCharacteristic = nil
    }

    private func scheduleNextTick() {
        transmitTimer?.invalidate()
        let interval = max(intervalMs / 1000.0, 0.02)
        transmitTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        tick()
    }

    private func tick() {
        guard isTransmitting, !queue.isEmpty else { return }
        let rawSet = queue[queueIndex % queue.count]
        queueIndex += 1
        let prepared = ContinuityGenerator.prepareForTransmit(rawSet)
        currentSet = prepared

        switch backendMode {
        case .coreBluetooth:
            transmitViaCoreBluetooth(prepared)
        case .externalBridgeWS:
            transmitViaWebSocket(prepared)
        case .externalBridgeBLE:
            transmitViaBLEBridge(prepared)
        }
        packetsSent += 1
    }

    private func transmitViaCoreBluetooth(_ set: AdvertisementSet) {
        guard peripheralManager.state == .poweredOn else {
            statusMessage = "Bluetooth is off"
            return
        }
        peripheralManager.stopAdvertising()
        var adDict: [String: Any] = [
            CBAdvertisementDataLocalNameKey: String(set.title.prefix(20))
        ]
        if let svc = set.payload.serviceData.first {
            let uuid = CBUUID(data: Data([UInt8(svc.serviceUUID16 & 0xFF), UInt8((svc.serviceUUID16 >> 8) & 0xFF)]))
            adDict[CBAdvertisementDataServiceUUIDsKey] = [uuid]
        }
        peripheralManager.startAdvertising(adDict)
        statusMessage = "CoreBluetooth LocalName/UUID: \(set.title)"
    }

    private func connectWebSocketIfNeeded() {
        guard webSocketTask == nil, let url = URL(string: bridgeEndpointURL) else { return }
        let task = URLSession.shared.webSocketTask(with: url)
        task.resume()
        webSocketTask = task
        statusMessage = "Connecting WS Bridge..."
    }

    private func transmitViaWebSocket(_ set: AdvertisementSet) {
        connectWebSocketIfNeeded()
        let frameHex = set.payload.encodedADFrame().hexString()
        let json = "{\"cmd\":\"adv\",\"hex\":\"\(frameHex)\",\"tx\":\(set.txPowerDbm)}"
        webSocketTask?.send(.string(json)) { [weak self] error in
            if let error {
                Task { @MainActor in
                    self?.statusMessage = "WS Error: \(error.localizedDescription)"
                }
            }
        }
        statusMessage = "WS Bridge TX: \(set.title)"
    }

    private func connectBLEBridgeIfNeeded() {
        if centralBridgeManager == nil {
            centralBridgeManager = CBCentralManager(delegate: self, queue: .main)
        }
        if bridgePeripheral == nil, centralBridgeManager?.state == .poweredOn {
            centralBridgeManager?.scanForPeripherals(withServices: [nusServiceUUID])
            statusMessage = "Scanning for ESP32 NUS Bridge..."
        }
    }

    private func transmitViaBLEBridge(_ set: AdvertisementSet) {
        guard let peripheral = bridgePeripheral, let char = bridgeRxCharacteristic else {
            connectBLEBridgeIfNeeded()
            return
        }
        let frame = set.payload.encodedADFrame()
        peripheral.writeValue(frame, for: char, type: .withoutResponse)
        statusMessage = "BLE Bridge TX: \(set.title)"
    }
}

extension BleTransmitterService: CBPeripheralManagerDelegate {
    public func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        peripheralState = peripheral.state
    }
}

extension BleTransmitterService: CBCentralManagerDelegate, CBPeripheralDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn && backendMode == .externalBridgeBLE && isTransmitting {
            central.scanForPeripherals(withServices: [nusServiceUUID])
        }
    }

    public func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        central.stopScan()
        bridgePeripheral = peripheral
        peripheral.delegate = self
        central.connect(peripheral)
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([nusServiceUUID])
        statusMessage = "Connected to BLE Bridge"
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == nusServiceUUID }) else { return }
        peripheral.discoverCharacteristics([nusRxCharUUID], for: service)
    }

    public func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        bridgeRxCharacteristic = service.characteristics?.first(where: { $0.uuid == nusRxCharUUID })
    }
}
