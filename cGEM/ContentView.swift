

import SwiftUI
import Charts

struct ContentView: View {
    @StateObject private var ble = BLEManager()
    @State private var selectedTab = 0 // Tracks the active tab index


    var body: some View {
        TabView {
            HomeView(ble: ble)
                .tabItem { Label("Home", systemImage: "house")}
                .tag(0)
            DevicesView(ble: ble)
                .tabItem { Label("Devices", systemImage: "iphone.gen2.radiowaves.left.and.right")}
                .tag(1)
            /*SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape")}
                .tag(2)*/
            AccountView()
                .tabItem { Label("Account", systemImage: "person.fill")}
                .tag(2)
        }
    }
}
