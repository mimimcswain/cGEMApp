import SwiftUI
import Charts

struct HomeView: View {

    @StateObject private var ble = BLEManager()
    @State private var csvSamples: [CurrentSample] = []

    // Convert current to concentration
    private func concentration(from current: Double) -> Double {
        (36.071 * current + 86.905) / 18.017
    }

    var body: some View {

        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
                .onAppear {
                    csvSamples = CSVLoader.loadSamples(from: "sample_data")
                }

            ScrollView {
                VStack(spacing: 24) {

                    // MARK: Header

                    VStack(spacing: 8) {

                        Text("cGEM")
                            .font(.title)
                            .fontWeight(.bold)

                        if let current = ble.latestCurrent {

                            Text(String(format: "%.2f mM",
                                        current))   // concentration(from: current)
                                .font(.system(size: 48, weight: .bold))

                        } else {

                            Text("--")
                                .font(.system(size: 48, weight: .bold))
                        }

                        /*Text("Concentration")
                            .foregroundStyle(.secondary)
                            .font(.title3)*/

                    }

                    // MARK: Chart Card

                    VStack {

                        Chart {

                            // Draw line only when data exists
                            //ForEach(ble.samples) { sample in
                            ForEach(ble.samples.isEmpty ? csvSamples : ble.samples) { sample in
                                LineMark(
                                    x: .value("Elapsed Time", sample.elapsedMinutes),
                                    y: .value(
                                        "Concentration",
                                        sample.current  // concentration(from: sample.current)
                                    )
                                )
                                .foregroundStyle(.blue)
                            }

                        }
                        .chartYScale(domain: 3...8)
                        .chartXAxis {

                            /*AxisMarks(values: .automatic) { value in
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel(
                                    format: .dateTime.hour().minute().second()
                                )
                            }*/
                                AxisMarks(values: .automatic) { value in
                                    AxisGridLine()
                                    AxisTick()
                                    AxisValueLabel {
                                        if let minutes = value.as(Double.self) {
                                            Text(String(format: "%.1f", minutes))
                                        }
                                    }
                                }
                            
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .frame(height: 230)

                    }
                    .padding()
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: .black.opacity(0.05),
                            radius: 8)

                    // MARK: Analytes

                    VStack(alignment: .leading, spacing: 8) {
                        
                        Text("ANALYTES")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                        
                        VStack(spacing: 0) {
                            
                            analyteRow(icon: "drop.fill", title: "Glucose")
                            Divider()
                            
                            analyteRow(icon: "sparkles", title: "Sodium")
                            Divider()
                            
                            analyteRow(icon: "testtube.2", title: "pH")
                            Divider()
                            
                            analyteRow(icon: "waveform.path.ecg", title: "Lactate")
                            
                        }
                        
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .black.opacity(0.05),
                                radius: 8)
                    }

                    // MARK: Buttons

                    HStack(spacing: 20) {

                        Button("Scan") {
                            ble.startScan()
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Disconnect") {
                            ble.disconnect()
                        }
                        .buttonStyle(.bordered)
                    }

                }
                .padding()
            }
        }
    }

    // MARK: Row

    @ViewBuilder
    private func analyteRow(icon: String,
                            title: String) -> some View {

        HStack {

            Image(systemName: icon)
                .foregroundStyle(.blue)
                .font(.title2)
                .frame(width: 35)

            Text(title)
                .font(.title3)

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(.gray)
        }
        .padding()
    }
}
