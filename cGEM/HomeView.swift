import SwiftUI
import Charts

private struct ChartPoint: Identifiable {
    let id = UUID()
    let timestamp: Date
    let value: Double
}

struct HomeView: View {
    @State private var selectedScopeHours = 3
    @State private var chartPoints: [ChartPoint] = []

    private var scopeCutoffDate: Date {
        Date().addingTimeInterval(-Double(selectedScopeHours) * 3600)
    }

    private var visibleChartPoints: [ChartPoint] {
        chartPoints.filter { $0.timestamp >= scopeCutoffDate }
    }

    private var latestConcentration: Double? {
        chartPoints.last?.value
    }

    /// Tight y-scale around visible data so small concentration swings are readable.
    private var yDomain: ClosedRange<Double> {
        let values = visibleChartPoints.map(\.value)
        guard let minValue = values.min(), let maxValue = values.max() else {
            return 0...16
        }

        let span = max(maxValue - minValue, 0.1)
        let padding = span * 0.15
        return (minValue - padding)...(maxValue + padding)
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
                        HStack(spacing: 8) {
                            ForEach([3, 6, 12, 24], id: \.self) { hours in
                                Button("\(hours)") {
                                    selectedScopeHours = hours
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(
                                    selectedScopeHours == hours ? Color.white : Color.blue
                                )
                                .padding(.vertical, 6)
                                .padding(.horizontal, 12)
                                .background(
                                    Capsule().fill(
                                        selectedScopeHours == hours
                                            ? Color.blue
                                            : Color.blue.opacity(0.12)
                                    )
                                )
                            }

                            Spacer()
                        }
                        .padding(.bottom, 8)

                        Chart {
                            ForEach(visibleChartPoints) { point in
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
                        .chartXScale(domain: scopeCutoffDate...Date())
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
            chartPoints = []
            return
        }

        // Align the CSV timeline so the final sample lands at "now".
        // CSV `time` values are elapsed hours from the start of the file.
        let now = Date()
        chartPoints = samples.map { sample in
            let hoursFromEnd = sample.elapsedHours - lastElapsedHours
            return ChartPoint(
                timestamp: now.addingTimeInterval(hoursFromEnd * 3600),
                value: sample.concentration
            )
        }
    }
}
