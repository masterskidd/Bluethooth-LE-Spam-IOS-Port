import SwiftUI

struct SettingsView: View {
    @Environment(BleTransmitterService.self) private var transmitter
    @Environment(AppThemeManager.self) private var theme

    var body: some View {
        @Bindable var tx = transmitter
        @Bindable var th = theme

        NavigationStack {
            Form {
                Section("Transmitter Backend") {
                    Picker("Mode", selection: $tx.backendMode) {
                        ForEach(TransmitterBackendMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    if transmitter.backendMode == .externalBridgeWS {
                        TextField("WebSocket URL", text: $tx.bridgeEndpointURL)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    VStack(alignment: .leading) {
                        Text("Broadcast Interval: \(Int(transmitter.intervalMs)) ms")
                            .font(.subheadline)
                        Slider(value: $tx.intervalMs, in: 20...1000, step: 10)
                            .tint(theme.swatch.color)
                    }

                    if transmitter.backendMode != .coreBluetooth {
                        Button("Disconnect Bridge", role: .destructive) {
                            transmitter.disconnectBridge()
                        }
                    }
                }

                Section("Appearance & Theme") {
                    Picker("Theme Mode", selection: $th.appearance) {
                        ForEach(AppearancePreference.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle("OLED Pure Black", isOn: $th.oledBlackBackground)
                        .tint(theme.swatch.color)

                    Picker("Accent Swatch", selection: $th.swatch) {
                        ForEach(AccentSwatch.allCases) { swatch in
                            HStack {
                                Circle()
                                    .fill(swatch.color)
                                    .frame(width: 14, height: 14)
                                Text(swatch.rawValue)
                            }
                            .tag(swatch)
                        }
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "2.0.0 (iOS Port)")
                    LabeledContent("Upstream", value: "simondankelmann/Bluetooth-LE-Spam")
                    LabeledContent("Fast Pair Catalog", value: "\(FastPairDeviceCatalog.devices.count) devices")
                }
            }
            .navigationTitle("Settings")
        }
    }
}
