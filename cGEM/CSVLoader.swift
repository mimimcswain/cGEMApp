//
//  CSVLoader.swift
//  cGEM
//
//  Created by Madeleine McSwain on 7/2/26.
//

import Foundation

struct CSVSample: Identifiable {
    let id = UUID()
    /// Elapsed time from the start of the CSV, in hours.
    let elapsedHours: Double
    /// Concentration in mM.
    let concentration: Double
}

enum CSVLoader {

    static func loadSamples(from fileName: String) -> [CSVSample] {
        guard let path = Bundle.main.path(forResource: fileName, ofType: "csv") else {
            print("CSV not found: \(fileName).csv")
            return []
        }

        do {
            let csv = try String(contentsOfFile: path, encoding: .utf8)
            let rows = csv.components(separatedBy: .newlines)

            var samples: [CSVSample] = []
            samples.reserveCapacity(max(rows.count - 1, 0))

            for row in rows.dropFirst() {
                let trimmed = row.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }

                let columns = trimmed.components(separatedBy: ",")
                guard columns.count >= 2,
                      let elapsedHours = Double(columns[0]),
                      let concentration = Double(columns[1]) else {
                    continue
                }

                samples.append(
                    CSVSample(
                        elapsedHours: elapsedHours,
                        concentration: concentration
                    )
                )
            }

            return samples
        } catch {
            print("Failed to load CSV:", error)
            return []
        }
    }
}
