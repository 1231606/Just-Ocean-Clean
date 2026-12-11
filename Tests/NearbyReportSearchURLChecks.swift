import Foundation

@main
struct NearbyReportSearchURLChecks {
    static func main() throws {
        let formatter = ISO8601DateFormatter()
        let now = formatter.date(from: "2026-12-08T14:51:07Z")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        guard
            let url = NearbyReportSearchURL.make(
                placeName: "Kailua Beach Park",
                address: "Kailua Beach Park, 279 Ka Elemakule Dr, Kailua, HI 96734, USA",
                now: now,
                calendar: calendar
            ),
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let query = components.queryItems?.first(where: { $0.name == "q" })?.value
        else {
            preconditionFailure("A valid HTTPS web-search URL should be generated.")
        }

        precondition(components.scheme == "https" && components.host == "www.google.com")
        precondition(query.contains("\"Kailua Beach Park\"") && query.contains("\"Kailua\""))
        precondition(query.contains("(litter OR trash OR garbage OR rubbish OR debris OR unclean OR dirty OR pollution)"))
        precondition(query.contains("after:2025-12-08"))
        precondition(query.contains("before:2026-12-09"))
        precondition(
            NearbyReportSearchURL.make(placeName: "   ", address: nil, now: now, calendar: calendar) == nil,
            "An empty place name must not create a broad search."
        )

        print("Nearby report search URL checks passed.")
    }
}
