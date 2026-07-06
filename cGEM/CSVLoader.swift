//
//  CSVLoader.swift
//  cGEM
//
//  Created by Madeleine McSwain on 7/2/26.
//


import Foundation

class CSVLoader {

    static func loadSamples(from fileName: String) -> [CurrentSample] {

        guard let path = Bundle.main.path(forResource: fileName, ofType: "csv") else {
            print("CSV not found")
            return []
        }

        do {

            let csv = try String(contentsOfFile: path)

            let rows = csv.components(separatedBy: .newlines)

            let start = Date()

            var samples: [CurrentSample] = []

            for row in rows.dropFirst() {

                let columns = row.components(separatedBy: ",")

                guard columns.count >= 2 else { continue }

                let time = Double(columns[0]) ?? 0
                let current = Double(columns[1]) ?? 0

                samples.append(
                    CurrentSample(
                        current: current,
                        elapsedMinutes: time
                    )
                )
            }

            return samples

        } catch {

            print(error)

            return []
        }
    }
}
