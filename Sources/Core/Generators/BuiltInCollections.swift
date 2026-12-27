import Foundation

public enum BuiltInCollections {
    public static func all() -> [AdvertisementCollection] {
        [
            AdvertisementCollection(
                title: "iOS 17 Crash & Action Modals",
                subtitle: "Apple Continuity Nearby Action & crash payloads",
                sets: ContinuityGenerator.ios17Crash() + ContinuityGenerator.actionModals(),
                isBuiltIn: true
            ),
            AdvertisementCollection(
                title: "Apple Proximity Pop-Ups",
                subtitle: "AirPods, Beats, and AirTag pairing pop-ups",
                sets: ContinuityGenerator.newDevices() + ContinuityGenerator.newAirtags() + ContinuityGenerator.notYourDevices(),
                isBuiltIn: true
            ),
            AdvertisementCollection(
                title: "Google Fast Pair",
                subtitle: "Debug, phone setup, and 2,900+ production devices",
                sets: FastPairGenerator.debug() + FastPairGenerator.phoneSetup() + FastPairGenerator.nonProduction() + FastPairGenerator.devices(),
                isBuiltIn: true
            ),
            AdvertisementCollection(
                title: "Microsoft Swift Pair",
                subtitle: "Windows 10/11 Swift Pair notifications",
                sets: SwiftPairGenerator.generate(),
                isBuiltIn: true
            ),
            AdvertisementCollection(
                title: "Samsung Easy Setup",
                subtitle: "Galaxy Buds & Galaxy Watch pairing frames",
                sets: EasySetupGenerator.buds() + EasySetupGenerator.watches(),
                isBuiltIn: true
            ),
            AdvertisementCollection(
                title: "Lovespouse BLE",
                subtitle: "Play & Stop command frames",
                sets: LovespouseGenerator.playSets() + LovespouseGenerator.stopSets(),
                isBuiltIn: true
            ),
            AdvertisementCollection(
                title: "Kitchen Sink",
                subtitle: "Mixed multi-platform payload rotation",
                sets: ContinuityGenerator.actionModals()
                    + ContinuityGenerator.newDevices()
                    + FastPairGenerator.debug()
                    + SwiftPairGenerator.generate()
                    + EasySetupGenerator.buds()
                    + EasySetupGenerator.watches(),
                isBuiltIn: true
            )
        ]
    }
}
