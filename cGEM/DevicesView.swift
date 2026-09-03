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

                Section("My Devices") {
                    ForEach(CGEMDevice.allCases) { device in
                        deviceRow(device: device)
                    }
                }
            }
            .navigationTitle("Devices")
        }
    }

    @ViewBuilder
    private func deviceRow(device: CGEMDevice) -> some View {
        Button {
            ble.connect(to: device)
        } label: {
            HStack {
                Text(device.displayName)
                    .font(.body)
                    .foregroundStyle(.primary)

                Spacer()

                Text(ble.connectionStatus(for: device))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
