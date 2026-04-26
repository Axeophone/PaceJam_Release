//
//  DatabaseDebugView.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 3/11/26.
//

import SwiftUI

struct DatabaseDebugView: View {

    @State private var query: String = "SELECT * FROM users;"
    @State private var results: String = "Results will appear here..."

    var body: some View {
        VStack(spacing: 16) {

            Text("Database Debugger")
                .font(.title2)
                .bold()

            // SQL Input
            TextEditor(text: $query)
                .frame(height: 120)
                .border(Color.gray)
                .padding(.horizontal)

            // Run Button
            Button("Run Query") {
                runQuery()
            }
            .buttonStyle(.borderedProminent)

            // Results Output
            ScrollView {
                Text(results)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .padding()

            Spacer()
        }
        .padding()
    }

    // MARK: - Run SQL
    private func runQuery() {

        guard let db = DatabaseManager.shared.database else {
            results = "❌ Database not open"
            return
        }

        var output = ""

        do {
            let rs = try db.executeQuery(query, values: nil)

            while rs.next() {

                // Get column names
                let columnCount = rs.columnCount

                for i in 0..<columnCount {

                    let name = rs.columnName(for: i)
                    let value = rs.object(forColumnIndex: i) ?? "NULL"

                    output += "\(name): \(value)\n"
                }

                output += "----------------------\n"
            }

            if output.isEmpty {
                output = "✅ Query ran. No rows returned."
            }

            results = output

        } catch {
            results = "❌ SQL Error:\n\(error.localizedDescription)"
        }
    }
}

#Preview {
    DatabaseDebugView()
}
