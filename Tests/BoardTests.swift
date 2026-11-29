import XCTest
@testable import PlanCore

final class BoardTests: XCTestCase {
    func testSimultaneousEventsStayInTheirColumns() {
        let day = Week(Date(timeIntervalSince1970: 0)).days[2]
        let entries = ["a", "b", "a"].map {
            Entry(calendarID: $0, title: "Probe", start: day.start, end: day.end, allDay: false)
        }
        let board = WeekBoard(entries)
        let first = Person(name: "Eins", calendars: ["a"])
        let second = Person(name: "Zwei", calendars: ["b"])
        XCTAssertEqual(Set(board.entries(for: first, on: day).map(\.id)), [entries[0].id, entries[2].id])
        XCTAssertEqual(board.entries(for: second, on: day).map(\.id), [entries[1].id])
        XCTAssertTrue(board.entries(for: Person(name: "Leer"), on: day).isEmpty)
    }
}
