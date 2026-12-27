import SwiftUI

struct PayloadLabView: View {
    @Environment(BleTransmitterService.self) private var transmitter
    @Environment(AppThemeManager.self) private var theme

    @State private var hexInput: String = "02 01 06 0B FF 4C 00 0F 05 C0 0B 64 73 A6"
    @State private var customTitle: String = "Custom Continuity Frame"
    @State private var swiftPairName: String = "Surface Headphones"

    private var parsedData: Data? {
        Data(hexString: hexInput)
    }

    private var dissectedFields: [DissectedADField] {
        guard let data = parsedData else { return [] }
        return BlePacketDissector.dissect(adFrame: data)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Quick Swift Pair Builder") {
                    TextField("Device Name", text: $swiftPairName)
                    Button("Load Swift Pair Frame") {
                        if let set = SwiftPairGenerator.generate(deviceNames: [swiftPairName]).first {
                            hexInput = set.rawFrameHex
                            customTitle = set.title
                        }
                    }
                    .tint(theme.swatch.color)
                }

                Section("Raw AD Hex Frame (Max 31 Bytes Legacy)") {
                    TextField("Title", text: $customTitle)
                    TextEditor(text: $hexInput)
                        .font(.system(.caption, design: .monospaced))
                        .frame(minHeight: 72)

                    if let data = parsedData {
                        HStack {
                            Text("Byte Length: \(data.count) / 31")
                                .font(.caption.bold())
                                .foregroundStyle(data.count <= 31 ? .green : .orange)
                            Spacer()
                            Button("Transmit") {
                                let set = AdvertisementSet(
                                    title: customTitle,
                                    target: .custom,
                                    type: .custom,
                                    payload: BleAdvertisePayload(
                                        includeDeviceName: true,
                                        localName: customTitle
                                    )
                                )
                                transmitter.start(sets: [set])
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.swatch.color)
                        }
                    } else {
                        Text("Invalid hexadecimal input")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("Live AD Structure Dissector") {
                    if dissectedFields.isEmpty {
                        Text("Enter valid BLE AD bytes to inspect fields.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(dissectedFields) { field in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(field.adTypeName)
                                        .font(.subheadline.bold())
                                    Spacer()
                                    Text(String(format: "0x%02X • %dB", field.adType, field.length))
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                                Text(field.summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle("Payload Lab")
        }
    }
}
