    import SwiftUI

    struct ContentView: View {
        @State private var street = ""
        @State private var number = ""
        @State private var city = ""
        @State private var result = ""

        var body: some View {
            VStack(spacing: 12) {
                TextField("Ulica", text: $street)
                TextField("Numer", text: $number)
                TextField("Miasto", text: $city)

                Button("Pobierz współrzędne") {
                    Task { await fetchCoordinates() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(street.trimmingCharacters(in: .whitespaces).isEmpty ||
                          city.trimmingCharacters(in: .whitespaces).isEmpty)

                if !result.isEmpty {
                    Text(result)
                        .multilineTextAlignment(.center)
                }
            }
            .textFieldStyle(.roundedBorder)
            .padding()
        }

        private func fetchCoordinates() async {
            let query = [street, number, city]
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: " ")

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

