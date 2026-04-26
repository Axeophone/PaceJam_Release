//
//  TrackDataView.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 10/23/25.
//

import SwiftUI

struct TrackDataView: View {
    @State private var apiResponse: String = "Waiting for response..."
    @State private var isLoading = false
    @State private var tempo: Double?
    @State private var genre: String?
    
    private let rapidAPIKey = "Your Rapid API Key"
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Track Data Test")
                .font(.largeTitle)
                .bold()
            
            if isLoading {
                ProgressView("Fetching data...")
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if let tempo = tempo, let genre = genre {
                            Text("Tempo: \(tempo, specifier: "%.2f")")
                                .font(.headline)
                            Text("Genre: \(genre)")
                                .font(.headline)
                        }
                        Text(apiResponse)
                            .font(.body)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.05))
                            .cornerRadius(10)
                    }
                }
            }
            
            Button("Test API Call") {
                Task {
                    await fetchTrackData()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    // MARK: - Test Fetch Function
    func fetchTrackData() async {
        await MainActor.run {
            isLoading = true
            tempo = nil
            genre = nil
        }
        
        let trackID = "2KtfCgvh5zQIa6cNJnElw8" // sample track ID
        guard let url = URL(string: "https://track-analysis.p.rapidapi.com/pktx/spotify/\(trackID)") else {
            await MainActor.run {
                apiResponse = "Invalid URL."
                isLoading = false
            }
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("track-analysis.p.rapidapi.com", forHTTPHeaderField: "x-rapidapi-host")
        request.addValue(rapidAPIKey, forHTTPHeaderField: "x-rapidapi-key")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                await MainActor.run {
                    apiResponse = "Invalid response type."
                    isLoading = false
                }
                return
            }
            
            if httpResponse.statusCode == 200 {
                let jsonString = String(data: data, encoding: .utf8) ?? "No readable data."
                
                // Parse JSON to extract tempo and genre
                if let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []),
                   let jsonDict = jsonObject as? [String: Any] {
                    let extractedTempo = jsonDict["tempo"] as? Double
                    let extractedGenre = jsonDict["genre"] as? String
                    await MainActor.run {
                        tempo = extractedTempo
                        genre = extractedGenre
                        apiResponse = "✅ Success (200):\n\n\(jsonString)"
                        isLoading = false
                    }
                } else {
                    await MainActor.run {
                        apiResponse = "✅ Success (200), but failed to parse tempo and genre.\n\n\(jsonString)"
                        isLoading = false
                    }
                }
            } else {
                await MainActor.run {
                    apiResponse = "❌ Error: HTTP \(httpResponse.statusCode)"
                    isLoading = false
                }
            }
            
        } catch {
            await MainActor.run {
                apiResponse = "❌ Request failed: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
}

#Preview {
    TrackDataView()
}

// MARK: - Preview
struct TrackDataView_Previews: PreviewProvider {
    static var previews: some View {
        TrackDataView()
    }
}
