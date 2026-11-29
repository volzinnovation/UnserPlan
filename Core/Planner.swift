import Foundation

struct Person: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var calendars = Set<String>()
}

struct Layout: Codable, Equatable {
    var people = (1...5).map { Person(name: "Person \($0)") }
    var shared = Person(name: "Gemeinsam")
    var showsShared = false
    var columns: [Person] { people + (showsShared ? [shared] : []) }

    mutating func add() { people.append(Person(name: "Neue Person")) }
    mutating func move(_ id: UUID, by delta: Int) {
        guard let i = people.firstIndex(where: { $0.id == id }),
              people.indices.contains(i + delta) else { return }
        people.swapAt(i, i + delta)
    }
    mutating func remove(_ id: UUID) { people.removeAll { $0.id == id } }
}

struct Entry: Identifiable {
    var id = UUID()
    let calendarID: String
    let title: String
    let start: Date
    let end: Date
    let allDay: Bool

    func appears(on day: DateInterval) -> Bool {
        if start == end { return start >= day.start && start < day.end }
        return start < day.end && end > day.start
    }
}

struct Week {
    var calendar: Calendar
    var days: [DateInterval]
    var start: Date { days[0].start }
    var end: Date { days[6].end }

    init(_ anchor: Date, zone: TimeZone = .current) {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        let midnight = c.startOfDay(for: anchor)
        let offset = (c.component(.weekday, from: midnight) + 5) % 7
        let monday = c.date(byAdding: .day, value: -offset, to: midnight)!
        calendar = c
        days = (0..<7).map { index in
            let date = c.date(byAdding: .day, value: index, to: monday)!
            return c.dateInterval(of: .day, for: date)!
        }
    }

    func shifted(_ weeks: Int) -> Date {
        calendar.date(byAdding: .weekOfYear, value: weeks, to: start)!
    }
}
