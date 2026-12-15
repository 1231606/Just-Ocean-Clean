import Foundation

@main
struct CleanupTimerChecks {
    static func main() throws {
        let start = Date(timeIntervalSinceReferenceDate: 1_000_000)
        var timer = CleanupTimer()
        precondition(!timer.hasStarted && !timer.isRunning)
        timer.start(at: start)
        timer.start(at: start.addingTimeInterval(10))
        precondition(timer.elapsed(at: start.addingTimeInterval(90)) == 90)
        precondition(timer.elapsed(at: start.addingTimeInterval(-5)) == 0)

        var draft = CleanupDraft.fresh()
        draft.location = "Local beach"
        draft.itemCounts[CleanupCategory.plasticBags.rawValue] = 4
        draft.timer = timer
        var data = AppData()
        data.cleanupDrafts = [draft]

        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("cleanup-timer-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        try JSONEncoder().encode(data).write(to: file, options: .atomic)
        let restored = try JSONDecoder().decode(AppData.self, from: Data(contentsOf: file))
        var restoredDraft = restored.cleanupDrafts[0]
        precondition(restoredDraft.itemTotal == 4)
        precondition(restoredDraft.timer?.elapsed(at: start.addingTimeInterval(120)) == 120)

        timer = restoredDraft.timer!
        timer.pause(at: start.addingTimeInterval(120))
        precondition(timer.elapsed(at: start.addingTimeInterval(300)) == 120)
        let paused = try JSONDecoder().decode(CleanupTimer.self, from: JSONEncoder().encode(timer))
        precondition(!paused.isRunning && paused.elapsed(at: start.addingTimeInterval(900)) == 120)
        timer.start(at: start.addingTimeInterval(300))
        timer.finish(at: start.addingTimeInterval(345))
        precondition(timer.isFinished && !timer.isRunning)
        precondition(timer.elapsed(at: start.addingTimeInterval(600)) == 165)
        precondition(CleanupTimer.formatted(timer.elapsed()) == "00:02:45")
        restoredDraft.timer = timer
        let record = CleanupRecord(draft: restoredDraft, completedAt: start.addingTimeInterval(600))
        precondition(record.durationSeconds == 165 && record.itemTotal == 4)
        let savedRecord = try JSONDecoder().decode(CleanupRecord.self, from: JSONEncoder().encode(record))
        precondition(savedRecord.durationSeconds == 165)

        timer.start(at: start.addingTimeInterval(700))
        precondition(!timer.isFinished && timer.elapsed(at: start.addingTimeInterval(710)) == 175)

        guard var legacyDraft = try JSONSerialization.jsonObject(with: JSONEncoder().encode(draft)) as? [String: Any],
              var legacyRecord = try JSONSerialization.jsonObject(with: JSONEncoder().encode(record)) as? [String: Any]
        else {
            preconditionFailure("Could not construct legacy cleanup data.")
        }
        legacyDraft.removeValue(forKey: "timer")
        let decodedDraft = try JSONDecoder().decode(CleanupDraft.self, from: JSONSerialization.data(withJSONObject: legacyDraft))
        precondition(decodedDraft.timer == nil && decodedDraft.itemTotal == 4)
        legacyRecord.removeValue(forKey: "durationSeconds")
        let decodedRecord = try JSONDecoder().decode(CleanupRecord.self, from: JSONSerialization.data(withJSONObject: legacyRecord))
        precondition(decodedRecord.durationSeconds == nil && decodedRecord.itemTotal == 4)
        precondition(CleanupRecord(draft: decodedDraft).durationSeconds == nil)
        print("Cleanup timer and offline persistence checks passed.")
    }
}
