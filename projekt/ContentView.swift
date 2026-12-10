import SwiftUI
import CoreLocation

struct ContentView: View {
    @State private var searchQuery = ""
    @State private var result = ""
    @State private var stationsText: [String] = []

    private var trimmedQuery: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasStreetAndCity: Bool {
        let parts = trimmedQuery.components(separatedBy: ",")
        if parts.count != 2 {
            return false
        }

        let street = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
        let city = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        return !street.isEmpty && !city.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Button("Pobierz stacje") {
                        Task { await fetchCoordinates() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!hasStreetAndCity)

                    if stationsText.isEmpty {
                        Text(result.isEmpty ? "Oddziel ulicę od miasta przecinkiem (np. Emilii Plater 10, Warszawa)." : result)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(result.isEmpty ? .secondary : .primary)
                    } else {
                        ForEach(stationsText, id: \.self) { line in
                            Text(line)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(.secondarySystemBackground))
                                )
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Stacje")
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
        if !hasStreetAndCity {
            result = "Oddziel ulicę od miasta przecinkiem (np. Emilii Plater 10, Warszawa)."
            return
        }

        stationsText = []
        result = ""

        let query = trimmedQuery
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let url = URL(string: "https://nominatim.openstreetmap.org/search?q=\(encodedQuery)&format=json&limit=1")!

        var request = URLRequest(url: url)
        request.setValue("systemy-mobilne-projekt/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let httpResponse = response as? HTTPURLResponse
            if httpResponse?.statusCode != 200 {
                result = "Błąd serwera"
                return
            }

            let coords = try JSONDecoder().decode(Coordinates.self, from: data)
            if coords.isEmpty {
                result = "Nie znaleziono adresu"
                return
            }

            let first = coords[0]
            if let lat = Double(first.lat), let lon = Double(first.lon) {
                let bikeURL = URL(string: "https://api.citybik.es/v2/networks")!
                let (bikeData, bikeResponse) = try await URLSession.shared.data(from: bikeURL)
                let httpBikeResponse = bikeResponse as? HTTPURLResponse
                if httpBikeResponse?.statusCode != 200 {
                    result = "Błąd serwera stacji"
                    return
                }

                let bike = try JSONDecoder().decode(Bike.self, from: bikeData)
                let userLoc = CLLocation(latitude: lat, longitude: lon)

                var items: [(text: String, distance: Double)] = []
                for net in bike.networks {
                    let netLoc = CLLocation(latitude: net.location.latitude, longitude: net.location.longitude)
                    let distKm = userLoc.distance(from: netLoc) / 1000
                    let text = String(format: "%@ (%@) — %.1f km", net.name, net.location.city, distKm)
                    items.append((text: text, distance: distKm))
                }

                items.sort { $0.distance < $1.distance }

                stationsText = []
                for item in items.prefix(5) {
                    stationsText.append(item.text)
                }

                if stationsText.isEmpty {
                    result = "Brak stacji"
                }
            } else {
                result = "Nie znaleziono adresu"
            }
        } catch {
            result = "Błąd połączenia: \(error.localizedDescription)"
        }
    }
}