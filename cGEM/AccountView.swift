//
//  AccountView.swift
//  cGEM
//
//  Created by Madeleine McSwain on 6/30/26.
//

import SwiftUI
import UserNotifications

struct AccountView: View {

    @AppStorage("fullName") private var fullName = ""
    @AppStorage("email") private var email = ""
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(.blue)

                        VStack(alignment: .leading) {
                            Text(fullName.isEmpty ? "Your Name" : fullName)
                                .font(.title3)
                                .bold()

                            Text(email.isEmpty ? "email@example.com" : email)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Account") {

                    NavigationLink {
                        ProfileView()
                    } label: {
                        Label("Profile", systemImage: "person")
                    }

                    NavigationLink {
                        Text("Device Settings")
                    } label: {
                        Label("Devices", systemImage: "antenna.radiowaves.left.and.right")
                    }

                    NavigationLink {
                        Text("Export Data")
                    } label: {
                        Label("Export Data", systemImage: "square.and.arrow.up")
                    }
                }

                Section("Preferences") {
                    Toggle("Notifications", isOn: $notificationsEnabled)
                        .onChange(of: notificationsEnabled) { _, isOn in
                            guard isOn else { return }

                            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                                if !granted {
                                    DispatchQueue.main.async {
                                        notificationsEnabled = false
                                    }
                                }
                            }
                        }
                    Toggle("Dark Mode", isOn: .constant(false))
                }

                Section("App") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Account")
        }
    }
}

