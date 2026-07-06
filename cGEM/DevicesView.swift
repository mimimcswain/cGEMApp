//
//  DevicesView.swift
//  cGEM
//
//  Created by Madeleine McSwain on 6/30/26.
//

import SwiftUI
import CoreBluetooth

struct DevicesView: View {
    @ObservedObject var ble: BLEManager

    var body: some View {
        NavigationStack {
            List {
                Section("Connection Status") {
                    Text(ble.status)
                        .foregroundStyle(.secondary)
                }

                Section("Connected Devices") {
                    if ble.connectedDevices.isEmpty {
                        Text("No connected devices")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(ble.connectedDevices, id: \.identifier) { device in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(device.name ?? "Unknown Device")
                                    .font(.headline)

                                Text(device.identifier.uuidString)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Devices")
        }
    }
}
