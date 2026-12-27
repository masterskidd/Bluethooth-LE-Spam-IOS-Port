# Bluetooth LE Spam (iOS Port & Upgrade)

Native SwiftUI iOS 17+ port of [simondankelmann/Bluetooth-LE-Spam](https://github.com/simondankelmann/Bluetooth-LE-Spam) with a byte-level AD dissector, live BLE Spam Detector, 2,883+ Fast Pair device catalog, and ESP32 BLE/WebSocket transmitter bridge.

## Building the `.ipa`

### Option A — GitHub Actions (No Mac Required)
Push this directory to a GitHub repository and trigger **Build Unsigned iOS IPA** (`.github/workflows/build-ipa.yml`). It runs on `macos-14`, executes `xcodegen generate`, runs `xcodebuild test`, archives the app, and uploads `BluetoothLESpam-unsigned.ipa` ready for AltStore, SideStore, TrollStore, or Xcode signing.

### Option B — Local macOS + Xcode
```bash
brew install xcodegen
xcodegen generate
xcodebuild archive \
  -project BluetoothLESpam.xcodeproj \
  -scheme BluetoothLESpam \
  -configuration Release \
  -archivePath build/BluetoothLESpam.xcarchive \
  -sdk iphoneos \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
mkdir -p build/Payload
cp -r build/BluetoothLESpam.xcarchive/Products/Applications/BluetoothLESpam.app build/Payload/
(cd build && zip -r BluetoothLESpam-unsigned.ipa Payload)
```

## Stock iOS `CoreBluetooth` Note
- **Spam Detector & Payload Lab**: 100% native on stock iOS via `CBCentralManager`.
- **Raw `0xFF`/`0x16` Frame Transmission**: Blocked by stock iOS `CBPeripheralManager`. Pair an ESP32/ESP32-S3 flashed with `ESP32Bridge/esp32_ble_bridge.ino` in **Settings → Transmitter Backend** to broadcast raw frames verbatim.
