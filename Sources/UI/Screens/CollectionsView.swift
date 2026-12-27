import SwiftUI

struct CollectionsView: View {
    @Environment(BleTransmitterService.self) private var transmitter
    @Environment(AppThemeManager.self) private var theme

    let collections: [AdvertisementCollection]
    @State private var searchText = ""
    @State private var exportedText: String?

    private var filteredCollections: [AdvertisementCollection] {
        guard !searchText.isEmpty else { return collections }
        return collections.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.subtitle.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List(filteredCollections) { col in
                NavigationLink {
                    CollectionDetailView(collection: col)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(col.title)
                                .font(.headline)
                            Spacer()
                            Text("\(col.sets.count)")
                                .font(.caption.bold().monospacedDigit())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(theme.swatch.color.opacity(0.2), in: Capsule())
                        }
                        Text(col.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .searchable(text: $searchText, prompt: "Search collections")
            .navigationTitle("Collections")
            .sheet(isPresented: Binding(get: { exportedText != nil }, set: { if !$0 { exportedText = nil } })) {
                if let text = exportedText {
                    ExportPreviewSheet(title: "Hex Export", content: text)
                }
            }
        }
    }
}

struct CollectionDetailView: View {
    @Environment(BleTransmitterService.self) private var transmitter
    @Environment(AppThemeManager.self) private var theme

    let collection: AdvertisementCollection
    @State private var query = ""
    @State private var showExport = false

    private var visibleSets: [AdvertisementSet] {
        let base = collection.sets.prefix(250)
        guard !query.isEmpty else { return Array(base) }
        return collection.sets.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        List {
            Section {
                Button {
                    transmitter.start(sets: collection.sets)
                } label: {
                    Label("Broadcast All (\(collection.sets.count) payloads)", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(theme.swatch.color)
                }

                Button {
                    showExport = true
                } label: {
                    Label("Export Raw AD Frames (Hex)", systemImage: "doc.text")
                }
            }

            Section("Payloads") {
                ForEach(visibleSets) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.title)
                                .font(.subheadline.bold())
                            Spacer()
                            Button("TX") {
                                transmitter.start(sets: [item])
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .tint(theme.swatch.color)
                        }
                        Text(item.rawFrameHex)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .searchable(text: $query, prompt: "Filter \(collection.sets.count) payloads")
        .navigationTitle(collection.title)
        .sheet(isPresented: $showExport) {
            ExportPreviewSheet(
                title: collection.title,
                content: BlePacketDissector.exportCollectionHex(collection)
            )
        }
    }
}
