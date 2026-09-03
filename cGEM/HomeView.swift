import SwiftUI
import Charts

private struct ChartPoint: Identifiable {
    let id: String
    let timestamp: Date
    let value: Double
}

struct HomeView: View {
    @ObservedObject var ble: BLEManager
    @State private var csvPoints: [ChartPoint] = []

    private func concentration(from current: Double) -> Double {
        (36.071 * current + 86.905) / 18.017
    }

    private var livePoints: [ChartPoint] {
        ble.samples.map { sample in
            ChartPoint(
                id: "ble-\(sample.id.uuidString)",
                timestamp: sample.timestamp,
                value: concentration(from: sample.current)
            )
        }
    }

    private var chartPoints: [ChartPoint] {
        csvPoints + livePoints
    }

    private var latestConcentration: Double? {
        if let current = ble.latestCurrent {
            return concentration(from: current)
        }
        return chartPoints.last?.value
    }

    /// Tight y-scale around data so small concentration swings are readable.
    private var yDomain: ClosedRange<Double> {
        let values = chartPoints.map(\.value)
        guard let minValue = values.min(), let maxValue = values.max() else {
            return 0...16
        }

        let span = max(maxValue - minValue, 0.1)
        let padding = span * 0.15
        return (minValue - padding)...(maxValue + padding)
    }

    private var xDomain: ClosedRange<Date>? {
        guard let first = chartPoints.first?.timestamp else { return nil }
        let last = max(chartPoints.last?.timestamp ?? first, Date())
        return first...last
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Text("cGEM")
                            .font(.title)
                            .fontWeight(.bold)

                        if let concentration = latestConcentration {
                            Text(String(format: "%.2f mM", concentration))
                                .font(.system(size: 48, weight: .bold))
                        } else {
                            Text("--")
                                .font(.system(size: 48, weight: .bold))
                        }
                    }

                    VStack {
                        Chart {
                            ForEach(chartPoints) { point in
                                LineMark(
                                    x: .value("Time", point.timestamp),
                                    y: .value("Concentration", point.value)
                                )
                                .foregroundStyle(.blue)
                            }

                            RuleMark(y: .value("Low threshold", 3.9))
                                .foregroundStyle(.red)
                                .lineStyle(StrokeStyle(lineWidth: 2))

                            RuleMark(y: .value("High threshold", 14.0))
                                .foregroundStyle(.yellow)
                                .lineStyle(StrokeStyle(lineWidth: 2))
                        }
                        .chartYScale(domain: yDomain)
                        .chartXScale(domain: xDomain ?? Date()...Date())
                        .chartXAxis {
                            AxisMarks(values: .automatic) { _ in
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel(
                                    format: .dateTime.hour().minute().second()
                                )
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
                    .shadow(color: .black.opacity(0.05), radius: 8)
                }
                .padding()
            }
        }
        .onAppear {
            loadCSVData()
        }
    }

    private func loadCSVData() {
        let samples = CSVLoader.loadSamples(from: "sample_data")
        guard let lastElapsedHours = samples.last?.elapsedHours else {
            csvPoints = []
            return
        }

        // Align the CSV timeline so the final sample lands at "now".
        // Live BLE samples continue after that point with real timestamps.
        let now = Date()
        csvPoints = samples.enumerated().map { index, sample in
            let hoursFromEnd = sample.elapsedHours - lastElapsedHours
            return ChartPoint(
                id: "csv-\(index)",
                timestamp: now.addingTimeInterval(hoursFromEnd * 3600),
                value: sample.concentration
            )
        }
    }
}
