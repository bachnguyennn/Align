import XCTest
import SwiftData
@testable import Align

/// Deleting one session from History (issue 8).
final class SessionDeletionTests: XCTestCase {
    @MainActor
    func testDeleteSessionRemovesItsEventsAndKeepsOtherSessions() throws {
        let suite = "align.tests.\(UUID().uuidString)"
        let environment = AppEnvironment(inMemory: true, defaults: UserDefaults(suiteName: suite)!)
        let store = environment.sessionStore
        let context = store.context
        let start = Date(timeIntervalSince1970: 1_000)

        let kept = store.startSession(startedAt: start, calibrationVersion: 1, status: .mock)
        let doomed = store.startSession(startedAt: start.addingTimeInterval(3_600), calibrationVersion: 1, status: .mock)
        for session in [kept, doomed, doomed] {
            let event = PostureEvent(
                startedAt: session.startedAt,
                endedAt: session.startedAt.addingTimeInterval(5),
                deviationType: "forward",
                durationSeconds: 5,
                peakDeviationDegrees: 12,
                reminderTriggered: false
            )
            context.insert(event)
            event.session = session
        }
        store.save()

        store.deleteSession(doomed)

        let sessions = try context.fetch(FetchDescriptor<MonitoringSession>())
        XCTAssertEqual(sessions.map(\.id), [kept.id], "only the chosen session is removed")
        let events = try context.fetch(FetchDescriptor<PostureEvent>())
        XCTAssertEqual(events.count, 1, "the deleted session's events are removed too")
        XCTAssertEqual(events.first?.session?.id, kept.id)
    }
}
