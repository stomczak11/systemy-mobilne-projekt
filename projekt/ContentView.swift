import SwiftUI

struct ContentView: View {
    @State private var searchQuery = ""
    @State private var result = ""

    private var trimmedQuery: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasStreetAndCity: Bool {
        let parts = trimmedQuery
            .split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        return parts.count == 2 && !parts[0].isEmpty && !parts[1].isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Button("Pobierz współrzędne") {
                    Task { await fetchCoordinates() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!hasStreetAndCity)

                if !result.isEmpty {
                    Text(result)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .navigationTitle("Współrzędne")
            .searchable(
                text: $searchQuery,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Ulica numer, Miasto (np. Zachodnia 1, Białystok)"
            )
            .onSubmit(of: .search) {
                Task { await fetchCoordinates() }
            }
        }
    }

    private func fetchCoordinates() async {
        guard hasStreetAndCity else {
            result = "Oddziel ulicę od miasta przecinkiem (np. Emilii Plater 10, Warszawa)."
            return
        }

        let query = trimmedQuery

        var components = URLComponents(string: "https://nominatim.openstreetmap.org/search")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: "1")
        ]

        guard let url = components?.url else { return }

        var request = URLRequest(url: url)
        request.setValue("systemy-mobilne-projekt/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                result = "Błąd serwera"
                return
            }
            if let first = try JSONDecoder().decode(Coordinates.self, from: data).first {
                result = "Szerokość (lat): \(first.lat)\nDługość (lon): \(first.lon)"
            } else {
                result = "Nie znaleziono adresu"
            }
        } catch {
            result = "Błąd połączenia: \(error.localizedDescription)"
        }
    }
}