import XCTest
@testable import BluetoothLESpam

final class PayloadGeneratorTests: XCTestCase {

    func testContinuityActionModalsPayloadFormat() {
        let sets = ContinuityGenerator.actionModals()
        XCTAssertEqual(sets.count, 16)
        for set in sets {
            let mfg = set.payload.manufacturerData.first
            XCTAssertNotNil(mfg)
            XCTAssertEqual(mfg?.manufacturerID, 0x004C)
            XCTAssertEqual(mfg?.payload.count, 7)
            XCTAssertEqual(mfg?.payload[0], 0x0F)
            XCTAssertEqual(mfg?.payload[1], 0x05)
        }
    }

    func testContinuityIos17CrashPayloadFormat() {
        let sets = ContinuityGenerator.ios17Crash()
        XCTAssertEqual(sets.count, 12)
        for set in sets {
            let mfg = set.payload.manufacturerData.first
            XCTAssertEqual(mfg?.payload.count, 13)
            XCTAssertEqual(mfg?.payload[7], 0x00)
            XCTAssertEqual(mfg?.payload[8], 0x00)
            XCTAssertEqual(mfg?.payload[9], 0x10)
        }
    }

    func testSwiftPairPayloadAndDissector() {
        let sets = SwiftPairGenerator.generate(deviceNames: ["Surface"])
        XCTAssertEqual(sets.count, 1)
        let mfg = sets[0].payload.manufacturerData[0]
        XCTAssertEqual(mfg.manufacturerID, 0x0006)
        XCTAssertTrue(mfg.payload.starts(with: [0x03, 0x00, 0x80]))

        let adFrame = sets[0].payload.encodedADFrame()
        XCTAssertLessThanOrEqual(adFrame.count, 31)
        let fields = BlePacketDissector.dissect(adFrame: adFrame)
        XCTAssertEqual(fields.count, 2) // Flags + Manufacturer Data
        XCTAssertEqual(fields[1].adType, 0xFF)
    }

    func testFastPairCatalogCountAndServiceData() {
        XCTAssertGreaterThan(FastPairDeviceCatalog.devices.count, 2800)
        let debugSets = FastPairGenerator.debug()
        XCTAssertEqual(debugSets.count, 15)
        let first = debugSets[0]
        XCTAssertEqual(first.payload.serviceData[0].serviceUUID16, 0xFE2C)
        XCTAssertEqual(first.payload.serviceData[0].payload.count, 3)
    }

    func testEasySetupBudsAndWatchPayloads() {
        let buds = EasySetupGenerator.buds()
        XCTAssertEqual(buds.count, 20)
        XCTAssertEqual(buds[0].payload.manufacturerData[0].manufacturerID, 0x0075)
        XCTAssertEqual(buds[0].payload.manufacturerData[0].payload.count, 24)

        let watches = EasySetupGenerator.watches()
        XCTAssertEqual(watches.count, 26)
        XCTAssertEqual(watches[0].payload.manufacturerData[0].payload.count, 11)
    }

    func testLovespousePayloads() {
        let plays = LovespouseGenerator.playSets()
        let stops = LovespouseGenerator.stopSets()
        XCTAssertEqual(plays.count, 27)
        XCTAssertEqual(stops.count, 3)
        XCTAssertEqual(plays[0].payload.manufacturerData[0].manufacturerID, 0x00FF)
        XCTAssertEqual(plays[0].payload.manufacturerData[0].payload.count, 18)
    }

    func testClassifierDetectsContinuityAndFastPair() {
        let crashSet = ContinuityGenerator.ios17Crash().first!
        let mfg = crashSet.payload.manufacturerData[0]
        var fullMfg = Data([UInt8(mfg.manufacturerID & 0xFF), UInt8((mfg.manufacturerID >> 8) & 0xFF)])
        fullMfg.append(mfg.payload)

        let detected = BlePacketDissector.classify(
            manufacturerData: fullMfg,
            serviceData: [:],
            localName: nil
        )
        XCTAssertEqual(detected?.protocolName, "Continuity iOS 17 Crash")
        XCTAssertEqual(detected?.target, .iOS)
    }
}
