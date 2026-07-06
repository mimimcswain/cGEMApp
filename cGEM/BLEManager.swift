import Foundation
import CoreBluetooth
import Combine

/*struct CurrentSample: Identifiable {
    let id = UUID()
    //let sample: Int
    let current: Double
    //let timestamp: Date
    let timestamp: Double
}*/

struct CurrentSample: Identifiable {
    let id = UUID()
    let current: Double
    let elapsedMinutes: Double
}

final class BLEManager: NSObject, ObservableObject {
    @Published var samples: [CurrentSample] = []
    @Published var status: String = "Idle"
    @Published var latestCurrent: Double?
    @Published var connectedDevices: [CBPeripheral] = []

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var startTime: Date?

    private let serviceUUID = CBUUID(string: "12345678-1234-5678-1234-56789abcdef0")
    private let currentUUID = CBUUID(string: "12345678-1234-5678-1234-56789abcdef1")
    private let smpUUID = CBUUID(string: "8D53DC1D-1DB7-4CD3-868B-8A527460AA84")

    override init() {
        super.init()
        print("BLEManager init")
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func startScan() {
        print("startScan() called")

        samples.removeAll()
        latestCurrent = nil
        startTime = Date()

        guard central.state == .poweredOn else {
            status = "Bluetooth not ready"
            print("Scan blocked, state =", central.state.rawValue)
            return
        }

        status = "Scanning..."
        print("Starting scan for all devices")
        print("Looking for advertised SMP UUID:", smpUUID)
        print("After connect, looking for custom service:", serviceUUID)
        print("After service discovery, looking for current characteristic:", currentUUID)

        central.scanForPeripherals(
            withServices: nil,
            options: [
                CBCentralManagerScanOptionAllowDuplicatesKey: false
            ]
        )
    }

    func disconnect() {
        print("disconnect() called")

        if let peripheral {
            print("Disconnecting from:", peripheral.name ?? "Unknown")
            central.cancelPeripheralConnection(peripheral)
        } else {
            print("No peripheral to disconnect")
        }
    }
}

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        print("BT state raw:", central.state.rawValue)

        switch central.state {
        case .poweredOn:
            status = "Bluetooth ready"
            print("BT powered on")

        case .poweredOff:
            status = "Bluetooth is off"
            print("BT powered off")

        case .unauthorized:
            status = "Bluetooth permission denied"
            print("BT unauthorized")

        case .unsupported:
            status = "Bluetooth unsupported"
            print("BT unsupported")

        case .resetting:
            status = "Bluetooth resetting"
            print("BT resetting")

        case .unknown:
            status = "Bluetooth state unknown"
            print("BT unknown")

        @unknown default:
            status = "Bluetooth unknown error"
            print("BT unknown default")
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {

        let advName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = peripheral.name ?? advName ?? "Unknown"

        print("--------------------------------")
        print("Found device:", name)
        print("Peripheral ID:", peripheral.identifier)
        print("RSSI:", RSSI)
        print("Advertisement data:", advertisementData)

        let advertisedServices =
            advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []

        if !advertisedServices.isEmpty {
            print("Advertised services:", advertisedServices)
        } else {
            print("No advertised service UUIDs")
        }

        let nameLooksRight =
            name.contains("SMP") ||
            name.contains("DFU") ||
            name.contains("NRF52")

        let advertisesSMP = advertisedServices.contains(smpUUID)

        if nameLooksRight || advertisesSMP {
            print("MATCH: connecting to:", name)

            status = "Connecting to \(name)"
            self.peripheral = peripheral
            self.peripheral?.delegate = self

            central.stopScan()
            print("Stopped scan")
            central.connect(peripheral, options: nil)
            print("Connect requested")
        } else {
            print("Not our device")
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didConnect peripheral: CBPeripheral) {
        print("Connected to:", peripheral.name ?? "Unknown")
        print("Discovering all services...")

        status = "Connected"
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        print("Failed to connect:", error?.localizedDescription ?? "unknown error")
        status = "Failed to connect"
    }

    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        print("Disconnected:", error?.localizedDescription ?? "no error")
        status = "Disconnected"
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverServices error: Error?) {

        if let error {
            print("Service discovery error:", error.localizedDescription)
            status = "Service discovery error"
            return
        }

        guard let services = peripheral.services else {
            print("No services found")
            status = "No services found"
            return
        }

        print("Discovered \(services.count) services:")

        for service in services {
            print("Service:", service.uuid)

            if service.uuid == serviceUUID {
                print("FOUND CUSTOM AD5940 SERVICE")
            }

            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {

        if let error {
            print("Characteristic discovery error for service \(service.uuid):",
                  error.localizedDescription)
            status = "Characteristic discovery error"
            return
        }

        guard let chars = service.characteristics else {
            print("No characteristics for service:", service.uuid)
            return
        }

        print("Characteristics for service:", service.uuid)

        for char in chars {
            print("Char:", char.uuid,
                  "props raw:", char.properties.rawValue,
                  "notify:", char.properties.contains(.notify),
                  "read:", char.properties.contains(.read),
                  "write:", char.properties.contains(.write))

            if char.uuid == currentUUID {
                print("FOUND CURRENT CHARACTERISTIC")
                print("Subscribing to notifications...")

                peripheral.setNotifyValue(true, for: char)
                status = "Subscribing"
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateNotificationStateFor characteristic: CBCharacteristic,
                    error: Error?) {

        if let error {
            print("Notify state error for \(characteristic.uuid):",
                  error.localizedDescription)
            status = "Notify error"
            return
        }

        print("Notify state changed for:", characteristic.uuid)
        print("isNotifying:", characteristic.isNotifying)

        if characteristic.uuid == currentUUID && characteristic.isNotifying {
            status = "Subscribed"
            print("SUBSCRIBED TO CURRENT DATA")
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {

        if let error {
            print("Notification error:", error.localizedDescription)
            return
        }

        print("Notification received from:", characteristic.uuid)

        guard characteristic.uuid == currentUUID else {
            print("Ignoring notification from non-current characteristic")
            return
        }

        guard let data = characteristic.value else {
            print("No data in notification")
            return
        }

        print("Raw data:", data as NSData)

        guard let text = String(data: data, encoding: .utf8) else {
            print("Could not decode notification as UTF-8")
            return
        }

        print("Text:", text)

        let parts = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: ",")

        guard parts.count == 2 else {
            print("Parse failed: expected 2 comma-separated fields, got", parts.count)
            return
        }

        guard let sampleNumber = Int(parts[0]) else {
            print("Parse failed sample:", parts[0])
            return
        }

        guard let current = Double(parts[1]) else {
            print("Parse failed current:", parts[1])
            return
        }

        let elapsedSeconds = Date().timeIntervalSince(startTime ?? Date())
        let elapsedMinutes = elapsedSeconds / 60.0

        latestCurrent = current

        samples.append(CurrentSample(
            current: current,
            elapsedMinutes: elapsedMinutes
        ))

        if samples.count > 500 {
            samples.removeFirst(samples.count - 500)
        }

        status = "Receiving"
        print("Parsed sample:", sampleNumber, "current:", current, "elapsed:", elapsedMinutes)
    }
}

