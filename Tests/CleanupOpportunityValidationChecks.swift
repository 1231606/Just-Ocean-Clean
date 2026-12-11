import Foundation

@main
struct CleanupOpportunityValidationChecks {
    static func main() {
        let opportunities = CleanupCatalog.opportunities
        precondition(opportunities.count == 3)
        precondition(Set(opportunities.map(\.id)).count == opportunities.count)
        precondition(opportunities.allSatisfy(\.isValid))

        guard
            let scheduled = opportunities.first(where: { $0.id == "surfrider-lime-bay-december-2026" }),
            case let .scheduled(date, time) = scheduled.schedule
        else {
            preconditionFailure("Surfrider's verified date and time must be retained.")
        }
        precondition(date.year == 2026 && date.month == 12 && date.day == 13)
        precondition(time == "11:00 AM–1:00 PM")
        precondition(scheduled.sourceURL.host == "vancouverisland.surfrider.ca")

        let flexible = opportunities.filter {
            if case .flexible = $0.schedule { return true }
            return false
        }
        precondition(flexible.count == 2)
        precondition(flexible.allSatisfy { $0.schedule.dateText.localizedCaseInsensitiveContains("no fixed date") })

        let invalid = CleanupOpportunitySchedule.scheduled(
            date: DateComponents(year: 2027, month: 2, day: 30),
            time: "11:00 AM"
        )
        precondition(!invalid.isValid)

        for source in [CleanupCatalog.crdEventsURL, CleanupCatalog.rdnEventsURL] {
            precondition(source.scheme == "https" && source.host != nil)
        }

        print("Cleanup opportunity validation passed.")
    }
}
