import SwiftUI

struct StartView: View {
    @Environment(BleTransmitterService.self) private var transmitter
    @Environment(BleScannerService.self) private var scanner
    @Environment(AppThemeManager.self) private var theme

    let collections: [AdvertisementCollection]
    @State private var selectedCollectionID: UUID?

    private var activeCollection: AdvertisementCollection? {
        if let id = selectedCollectionID, let match = collections.first(where: { $0.id == id }) {
            return match
        }
        return collections.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statusBanner
                    quickLaunchCard
                    telemetryGrid
                    iOSConstraintNotice
                }
                .padding()
            }
            .navigationTitle("BLE Spam")
            .background(theme.oledBlackBackground ? Color.black.ignoresSafeArea() : Color(.systemGroupedBackground).ignoresSafeArea())
        }
    }

    private var statusBanner: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(transmitter.isTransmitting ? Color.green : Color.secondary.opacity(0.4))
                .frame(width: 12, height: 12)
                .shadow(color: transmitter.isTransmitting ? .green : .clear, radius: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text(transmitter.isTransmitting ? "Transmitting Active" : "Standby")
                    .font(.headline)
                Text(transmitter.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(transmitter.backendMode.rawValue)
                .font(.caption2.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(theme.swatch.color.opacity(0.18), in: Capsule())
                .foregroundStyle(theme.swatch.color)
        }
        .glassCard(accent: theme.swatch.color)
    }

    private var quickLaunchCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Start Collection")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Picker("Collection", selection: $selectedCollectionID) {
                ForEach(collections) { col in
                    Text("\(col.title) (\(col.sets.count))").tag(Optional(col.id))
                }
            }
            .pickerStyle(.menu)
            .tint(theme.swatch.color)

            if let current = transmitter.currentSet {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Now Broadcasting: \(current.title)")
                        .font(.caption.bold())
                    Text(current.rawFrameHex)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
            }

            Button {
                if transmitter.isTransmitting {
                    transmitter.stop()
                } else if let col = activeCollection {
                    transmitter.start(sets: col.sets)
                }
            } label: {
                Label(
                    transmitter.isTransmitting ? "Stop Transmission" : "Start Transmission",
                    systemImage: transmitter.isTransmitting ? "stop.fill" : "antenna.radiowaves.left.and.right"
                )
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(transmitter.isTransmitting ? .red : theme.swatch.color)
        }
        .glassCard(accent: theme.swatch.color)
    }

    private var telemetryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            metricTile(title: "Frames Sent", value: "\(transmitter.packetsSent)", icon: "paperplane.fill")
            metricTile(title: "Interval", value: "\(Int(transmitter.intervalMs)) ms", icon: "timer")
            metricTile(title: "Threats Detected", value: "\(scanner.detectedThreats.count)", icon: "shield.lefthalf.filled")
            metricTile(title: "Scan Rate", value: "\(scanner.rawPacketsPerSecond) pps", icon: "waveform.path.ecg")
        }
    }

    private func metricTile(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(accent: theme.swatch.color)
    }

    private var iOSConstraintNotice: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(theme.swatch.color)
            Text("Stock iOS CoreBluetooth restricts raw Manufacturer/Service Data TX. Use Detector & Payload Lab natively, or pair an ESP32 Bridge in Settings for raw 0xFF/0x16 frame TX.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .glassCard(accent: theme.swatch.color)
    }
}
