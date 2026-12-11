import Foundation

enum CleanupOpportunityCategory {
    case shoreline
    case trail

    var symbol: String {
        switch self {
        case .shoreline: "water.waves"
        case .trail: "figure.hiking"
        }
    }
}

enum CleanupOpportunitySchedule {
    case scheduled(date: DateComponents, time: String)
    case flexible(dateText: String, timeText: String)

    var dateText: String {
        switch self {
        case let .scheduled(components, _):
            guard let date = Calendar(identifier: .gregorian).date(from: components) else {
                return "Date to be confirmed"
            }
            return date.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
        case let .flexible(dateText, _):
            return dateText
        }
    }

    var timeText: String {
        switch self {
        case let .scheduled(_, time):
            time
        case let .flexible(_, timeText):
            timeText
        }
    }

    var isValid: Bool {
        switch self {
        case let .scheduled(components, time):
            guard
                let date = Calendar(identifier: .gregorian).date(from: components),
                !time.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else {
                return false
            }
            let verified = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            return verified.year == components.year
                && verified.month == components.month
                && verified.day == components.day
        case let .flexible(dateText, timeText):
            return !dateText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !timeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var isUpcoming: Bool {
        switch self {
        case let .scheduled(components, _):
            guard let date = Calendar.current.date(from: components) else { return false }
            return Calendar.current.startOfDay(for: date) >= Calendar.current.startOfDay(for: .now)
        case .flexible:
            return true
        }
    }
}

struct CleanupOpportunity: Identifiable {
    let id: String
    let title: String
    let organization: String
    let region: String
    let details: String
    let category: CleanupOpportunityCategory
    let schedule: CleanupOpportunitySchedule
    let sourceURL: URL

    var isUpcoming: Bool { schedule.isUpcoming }

    var isValid: Bool {
        !id.isEmpty
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !organization.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !region.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !details.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && schedule.isValid
            && sourceURL.scheme == "https"
            && sourceURL.host != nil
    }
}

enum CleanupCatalog {
    static let checkedOnText = "Sources checked Dec 9, 2026"
    static let checkedOn = DateComponents(year: 2026, month: 12, day: 9)

    static let oceanWiseJoinURL = makeURL("https://ocean.org/action/join-a-shoreline-cleanup/")
    static let oceanWiseLeadURL = makeURL("https://ocean.org/action/lead-a-shoreline-cleanup/")
    static let crdEventsURL = makeURL("https://www.crd.ca/your-community/community-events")
    static let rdnEventsURL = makeURL("https://www.rdn.ca/news-notices-events/events-calendar")

    static let opportunities = [
        CleanupOpportunity(
            id: "surfrider-lime-bay-december-2026",
            title: "December Beach Cleanup",
            organization: "Surfrider Foundation South Vancouver Island",
            region: "Lime Bay · South Vancouver Island",
            details: "Join the local team for a community beach cleanup. Collected debris will be sorted, recycled and disposed of with the event's cleanup partners.",
            category: .shoreline,
            schedule: .scheduled(
                date: DateComponents(year: 2026, month: 12, day: 13),
                time: "11:00 AM–1:00 PM"
            ),
            sourceURL: makeURL("https://vancouverisland.surfrider.ca/events/december-beach-cleanup-2")
        ),
        CleanupOpportunity(
            id: "ocean-wise-join-shoreline-cleanup",
            title: "Join an Ocean Wise Shoreline Cleanup",
            organization: "Ocean Wise",
            region: "Vancouver Island — check available sites",
            details: "Browse the official cleanup listings and join a community shoreline cleanup. Local dates, meeting places and availability are set by organizers.",
            category: .shoreline,
            schedule: .flexible(
                dateText: "No fixed date — check official listings",
                timeText: "Times vary by local organizer"
            ),
            sourceURL: oceanWiseJoinURL
        ),
        CleanupOpportunity(
            id: "ocean-wise-lead-shoreline-cleanup",
            title: "Lead a Shoreline Cleanup",
            organization: "Ocean Wise",
            region: "Choose a Vancouver Island shoreline",
            details: "Set a cleanup date and location with Ocean Wise, then use its resources to guide volunteers and report collected litter data.",
            category: .shoreline,
            schedule: .flexible(
                dateText: "No fixed date — choose a date",
                timeText: "Set by the cleanup leader"
            ),
            sourceURL: oceanWiseLeadURL
        )
    ]

    private static func makeURL(_ string: String) -> URL {
        guard let url = URL(string: string), url.scheme == "https", url.host != nil else {
            preconditionFailure("Invalid official cleanup source URL: \(string)")
        }
        return url
    }
}
