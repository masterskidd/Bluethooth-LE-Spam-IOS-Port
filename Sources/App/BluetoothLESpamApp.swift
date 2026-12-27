import SwiftUI
import SwiftData

@main
struct BluetoothLESpamApp: App {
    @State private var scanner = BleScannerService()
    @State private var transmitter = BleTransmitterService()
    @State private var theme = AppThemeManager()

    private let builtInCollections = BuiltInCollections.all()

    var body: some Scene {
        WindowGroup {
            TabView {
                StartView(collections: builtInCollections)
                    .tabItem {
                        Label("Start", systemImage: "bolt.horizontal.fill")
                    }

                CollectionsView(collections: builtInCollections)
                    .tabItem {
                        Label("Collections", systemImage: "square.stack.3d.up.fill")
                    }

                DetectorView()
                    .tabItem {
                        Label("Detector", systemImage: "wave.3.left.circle.fill")
                    }

                PayloadLabView()
                    .tabItem {
                        Label("Lab", systemImage: "wrench.and.screwdriver.fill")
                    }

                SettingsView()
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
            }
            .environment(scanner)
            .environment(transmitter)
            .environment(theme)
            .tint(theme.swatch.color)
            .preferredColorScheme(theme.appearance.colorScheme)
        }
        .modelContainer(for: PersistedCollection.self)
    }
}
