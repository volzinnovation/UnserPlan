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

    func testDaySegmentsClipEventsAndKeepExclusiveEnd() {
        let zone = TimeZone(secondsFromGMT: 0)!
        let week = Week(Date(timeIntervalSince1970: 0), zone: zone)
        let firstDay = week.days[0]
        let secondDay = week.days[1]
        let thirdDay = week.days[2]
        let person = Person(name: "Eins", calendars: ["a"])
        let overnight = Entry(
            calendarID: "a", title: "Nachtfahrt",
            start: firstDay.end.addingTimeInterval(-7200),
            end: secondDay.start.addingTimeInterval(7200), allDay: false
        )
        let endsAtMidnight = Entry(
            calendarID: "a", title: "Probestunde",
            start: firstDay.start.addingTimeInterval(3600), end: firstDay.end, allDay: false
        )
        let trip = Entry(
            calendarID: "a", title: "Ausflug",
            start: firstDay.start, end: thirdDay.start, allDay: true
        )
        let board = WeekBoard([overnight, endsAtMidnight, trip])

        let first = board.segments(for: person, on: firstDay)
        XCTAssertEqual(first.map(\.id), [trip.id, endsAtMidnight.id, overnight.id])
        XCTAssertEqual(first.last?.end, firstDay.end)
        XCTAssertEqual(first.last?.continuesFromPreviousDay, false)
        XCTAssertEqual(first.last?.continuesIntoNextDay, true)
        XCTAssertEqual(first[1].continuesIntoNextDay, false)

        let second = board.segments(for: person, on: secondDay)
        XCTAssertEqual(second.map(\.id), [trip.id, overnight.id])
        XCTAssertEqual(second.last?.start, secondDay.start)
        XCTAssertEqual(second.last?.end, overnight.end)
        XCTAssertEqual(second.last?.continuesFromPreviousDay, true)
        XCTAssertEqual(second.last?.continuesIntoNextDay, false)
        XCTAssertEqual(second.first?.continuesFromPreviousDay, true)
        XCTAssertEqual(second.first?.continuesIntoNextDay, false)
        XCTAssertTrue(board.segments(for: person, on: thirdDay).isEmpty)
    }
}
