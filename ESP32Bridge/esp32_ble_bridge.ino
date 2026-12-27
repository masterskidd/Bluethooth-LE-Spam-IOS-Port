/*
 * ESP32 / ESP32-S3 NimBLE Companion Bridge for Bluetooth LE Spam iOS
 * Receives raw AD frames over Nordic UART Service (NUS) from the iOS app
 * and broadcasts them verbatim over BLE (bypassing iOS CoreBluetooth TX limits).
 *
 * Dependencies: NimBLE-Arduino (>= 1.4.0)
 */

#include <NimBLEDevice.h>

#define NUS_SERVICE_UUID "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
#define NUS_RX_CHAR_UUID "6E400002-B5A3-F393-E0A9-E50E24DCCA9E"

static NimBLEAdvertising* pAdvertising = nullptr;

class BridgeRxCallbacks : public NimBLECharacteristicCallbacks {
    void onWrite(NimBLECharacteristic* pCharacteristic) override {
        std::string rxValue = pCharacteristic->getValue();
        if (rxValue.empty() || rxValue.size() > 31) return;

        pAdvertising->stop();
        NimBLEAdvertisementData advData;
        advData.addData(rxValue);
        pAdvertising->setAdvertisementData(advData);
        pAdvertising->start();
    }
};

void setup() {
    Serial.begin(115200);
    NimBLEDevice::init("BLE-Spam-Bridge");
    NimBLEDevice::setPower(ESP_PWR_LVL_P9);

    NimBLEServer* pServer = NimBLEDevice::createServer();
    NimBLEService* pService = pServer->createService(NUS_SERVICE_UUID);
    NimBLECharacteristic* pRxChar = pService->createCharacteristic(
        NUS_RX_CHAR_UUID,
        NIMBLE_PROPERTY::WRITE_NR | NIMBLE_PROPERTY::WRITE
    );
    pRxChar->setCallbacks(new BridgeRxCallbacks());
    pService->start();

    pAdvertising = NimBLEDevice::getAdvertising();
    pAdvertising->addServiceUUID(NUS_SERVICE_UUID);
    pAdvertising->start();
    Serial.println("ESP32 BLE-Spam-Bridge ready");
}

void loop() {
    delay(100);
}
