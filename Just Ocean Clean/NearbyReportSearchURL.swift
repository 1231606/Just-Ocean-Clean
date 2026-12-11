import Foundation

enum NearbyReportSearchURL {
    static func make(
        placeName: String,
        address: String?,
        now: Date = .now,
        calendar sourceCalendar: Calendar = .current
    ) -> URL? {
        let placeName = placeName
            .replacingOccurrences(of: "\"", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !placeName.isEmpty else { return nil }

        let calendar = sourceCalendar
        let cutoff = calendar.date(byAdding: .month, value: -12, to: now)
            ?? now.addingTimeInterval(-365 * 24 * 60 * 60)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            ?? now.addingTimeInterval(24 * 60 * 60)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"

        let addressParts = address?
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } ?? []
        let locality = addressParts.dropFirst().first {
            $0.count > 2 && $0.rangeOfCharacter(from: .decimalDigits) == nil
        }?
            .replacingOccurrences(of: "\"", with: "")
        let terms = "(litter OR trash OR garbage OR rubbish OR debris OR unclean OR dirty OR pollution)"
        var query = "\"\(placeName)\""
        if let locality, !locality.isEmpty {
            query += " \"\(locality)\""
        }
        query += " \(terms) after:\(formatter.string(from: cutoff)) before:\(formatter.string(from: tomorrow))"

        var components = URLComponents(string: "https://www.google.com/search")
        components?.queryItems = [URLQueryItem(name: "q", value: query)]
        guard
            let url = components?.url,
            url.scheme == "https",
            url.host == "www.google.com"
        else {
            return nil
        }
        return url
    }
}
