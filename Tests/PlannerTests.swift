import XCTest
@testable import PlanCore

final class PlannerTests: XCTestCase {
    let zone = TimeZone(identifier: "Europe/Berlin")!
    func date(_ value: String) -> Date { ISO8601DateFormatter().date(from: value)! }

    func testColumnCountsAndPersistence() throws {
        var layout = Layout()
        XCTAssertEqual(layout.columns.count, 5)
        layout.add()
        XCTAssertEqual(layout.columns.count, 6)
        for _ in 0..<18 { layout.add() }
        let id = layout.people.last!.id
        layout.people[23].calendars = ["fiction"]
        layout.move(id, by: -1)
        XCTAssertEqual(layout.people[22].id, id)
        layout.showsShared = true
        XCTAssertEqual(layout.columns.count, 25)
        XCTAssertEqual(layout.columns.last, layout.shared)
        XCTAssertEqual(try JSONDecoder().decode(Layout.self, from: JSONEncoder().encode(layout)), layout)
        layout.remove(id)
        XCTAssertEqual(layout.people.count, 23)
        XCTAssertFalse(layout.people.contains { $0.id == id })
        for person in layout.people { layout.remove(person.id) }
        XCTAssertEqual(layout.columns, [layout.shared])
        layout.showsShared = false
        XCTAssertTrue(layout.columns.isEmpty)
    }

    func testDSTWeeksAndMonday() {
        for (anchor, hours) in [("2026-03-29T12:00:00Z", 23), ("2026-10-25T12:00:00Z", 25)] {
            let w = Week(date(anchor), zone: zone)
            XCTAssertEqual(w.calendar.component(.weekday, from: w.start), 2)
            XCTAssertEqual(w.days.last!.duration, Double(hours * 3600))
            XCTAssertEqual(w.shifted(1), w.end)
            XCTAssertEqual(Week(w.shifted(-1), zone: zone).end, w.start)
        }
    }

    func testExclusiveEndAndOccurrences() {
        let w = Week(date("2026-12-31T12:00:00Z"), zone: zone)
        for allDay in [true, false] {
            let trip = Entry(calendarID: "fixture", title: "Probe", start: w.shifted(-1), end: w.days[1].end, allDay: allDay)
            XCTAssertEqual(w.days.filter { trip.appears(on: $0) }.count, 2)
        }
        let occurrences = [0, 2, 4].map { Entry(calendarID: "series", title: "Probe", start: w.days[$0].start, end: w.days[$0].start, allDay: false) }
        XCTAssertEqual(w.days.map { day in occurrences.filter { $0.appears(on: day) }.count }, [1,0,1,0,1,0,0])
    }
}
