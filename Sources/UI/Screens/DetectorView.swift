import SwiftUI

struct DetectorView: View {
    @Environment(BleScannerService.self) private var scanner
    @Environment(AppThemeManager.self) private var theme

    @State private var selectedTargetFilter: AdvertisementTarget?
    @State private var inspectedThreat: ScannedThreatPacket?
    @State private var exportedJSON: String?

    private var filteredThreats: [ScannedThreatPacket] {
        guard let filter = selectedTargetFilter else { return scanner.detectedThreats }
        return scanner.detectedThreats.filter { $0.signature.target == filter }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerControls
                filterStrip
                threatList
            }
            .navigationTitle("Spam Detector")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        exportedJSON = scanner.exportLogJSON()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(scanner.detectedThreats.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") {
                        scanner.clearHistory()
                    }
                    .disabled(scanner.detectedThreats.isEmpty)
                }
            }
            .sheet(item: $inspectedThreat) { threat in
                ThreatInspectorSheet(threat: threat)
            }
            .sheet(isPresented: Binding(get: { exportedJSON != nil }, set: { if !$0 { exportedJSON = nil } })) {
                if let json = exportedJSON {
                    ExportPreviewSheet(title: "Detector Log (JSON)", content: json)
                }
            }
            .background(theme.oledBlackBackground ? Color.black.ignoresSafeArea() : Color(.systemGroupedBackground).ignoresSafeArea())
        }
    }

    private var headerControls: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(scanner.isScanning ? "Scanning BLE Spectrum" : "Scanner Paused")
                    .font(.headline)
                Text("\(scanner.totalPacketsObserved) frames • \(scanner.rawPacketsPerSecond) pps")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                scanner.isScanning ? scanner.stopScanning() : scanner.startScanning()
            } label: {
                Label(scanner.isScanning ? "Stop" : "Scan", systemImage: scanner.isScanning ? "pause.fill" : "dot.radiowaves.left.and.right")
                    .font(.subheadline.bold())
            }
            .buttonStyle(.borderedProminent)
            .tint(scanner.isScanning ? .orange : theme.swatch.color)
        }
        .padding()
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", target: nil)
                ForEach(AdvertisementTarget.allCases) { target in
                    filterChip(title: target.rawValue, target: target)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
    }

    private func filterChip(title: String, target: AdvertisementTarget?) -> some View {
        let isSelected = selectedTargetFilter == target
        return Button {
            selectedTargetFilter = target
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? theme.swatch.color : Color.secondary.opacity(0.16), in: Capsule())
                .foregroundStyle(isSelected ? .black : .primary)
        }
    }

    private var threatList: some View {
        Group {
            if filteredThreats.isEmpty {
                ContentUnavailableView(
                    "No BLE Spam Detected",
                    systemImage: "wave.3.left.circle",
                    description: Text(scanner.isScanning ? "Listening for Apple Continuity, Fast Pair, Swift Pair, Easy Setup, and Flipper beacons..." : "Tap Scan to monitor nearby BLE traffic.")
                )
            } else {
                List(filteredThreats) { threat in
                    Button {
                        inspectedThreat = threat
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: threat.signature.target.symbolName)
                                .font(.title3)
                                .foregroundStyle(theme.swatch.color)
                                .frame(width: 32)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(threat.signature.protocolName)
                                    .font(.subheadline.bold())
                                Text(threat.signature.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("Frames: \(threat.packetCount) • ~\(String(format: "%.1f", threat.estimatedDistanceMeters))m")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.tertiary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("\(threat.rssi) dBm")
                                    .font(.caption.bold().monospacedDigit())
                                    .foregroundStyle(rssiColor(threat.rssi))
                                Text("\(Int(threat.signature.confidence * 100))%")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
            }
        }
    }

    private func rssiColor(_ rssi: Int) -> Color {
        if rssi >= -60 { return .red }
        if rssi >= -78 { return .orange }
        return .green
    }
}

struct ThreatInspectorSheet: View {
    let threat: ScannedThreatPacket
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Classification") {
                    LabeledContent("Protocol", value: threat.signature.protocolName)
                    LabeledContent("Target", value: threat.signature.target.rawValue)
                    LabeledContent("Detail", value: threat.signature.detail)
                    LabeledContent("RSSI", value: "\(threat.rssi) dBm")
                    LabeledContent("Est. Distance", value: String(format: "%.2f m", threat.estimatedDistanceMeters))
                    LabeledContent("Packet Rate", value: String(format: "%.1f pps", threat.packetsPerSecond))
                }
                if let mfg = threat.rawManufacturerData {
                    Section("Raw Manufacturer Data") {
                        Text(mfg.hexString(separatedBy: " "))
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
                if !threat.rawServiceData.isEmpty {
                    Section("Service Data") {
                        ForEach(Array(threat.rawServiceData.keys.sorted()), id: \.self) { uuid in
                            if let data = threat.rawServiceData[uuid] {
                                LabeledContent(String(format: "0x%04X", uuid), value: data.hexString(separatedBy: " "))
                                    .font(.system(.caption, design: .monospaced))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Packet Inspector")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct ExportPreviewSheet: View {
    let title: String
    let content: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(content)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
