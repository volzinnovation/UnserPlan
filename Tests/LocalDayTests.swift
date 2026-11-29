import XCTest
@testable import PlanCore

final class LocalDayTests: XCTestCase {
    func testLocalMidnightsAtBothTransitions() {
        let berlin = LocalDay.calendar(zone: TimeZone(identifier: "Europe/Berlin")!)
        for (start, hours) in [("2026-03-28T16:30:00Z", 23), ("2026-10-24T16:30:00Z", 25)] {
            let now = ISO8601DateFormatter().date(from: start)!
            let days = LocalDay.timeline(from: now, in: berlin)
            XCTAssertEqual(days.first, now)
            XCTAssertEqual(days.count, 8)
            XCTAssertEqual(days[2].timeIntervalSince(days[1]), Double(hours * 3600))
            XCTAssertTrue(days.dropFirst().allSatisfy { berlin.startOfDay(for: $0) == $0 })
        }
    }

    func testTravelAndYearChange() {
        let now = ISO8601DateFormatter().date(from: "2026-12-31T23:30:00Z")!
        let berlin = LocalDay.calendar(zone: TimeZone(identifier: "Europe/Berlin")!)
        let ny = LocalDay.calendar(zone: TimeZone(identifier: "America/New_York")!)
        XCTAssertEqual(berlin.component(.day, from: now), 1)
        XCTAssertEqual(ny.component(.day, from: now), 31)
        XCTAssertEqual(ny.component(.year, from: LocalDay.nextBoundary(after: now, in: ny)), 2027)
        XCTAssertNotEqual(LocalDay.nextBoundary(after: now, in: ny), LocalDay.nextBoundary(after: now, in: berlin))
    }
}
