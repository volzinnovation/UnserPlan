import Foundation

struct WeekBoard {
    private let byCalendar: [String: [Entry]]

    init(_ entries: [Entry]) {
        byCalendar = Dictionary(grouping: entries, by: \.calendarID)
    }

    func entries(for column: Person, on day: DateInterval) -> [Entry] {
        column.calendars.flatMap { byCalendar[$0] ?? [] }
            .filter { $0.appears(on: day) }
            .sorted {
                if $0.allDay != $1.allDay { return $0.allDay }
                return ($0.start, $0.title) < ($1.start, $1.title)
            }
    }

    func segments(for column: Person, on day: DateInterval) -> [DayEntrySegment] {
        entries(for: column, on: day).map { DayEntrySegment(entry: $0, day: day) }
    }
}

struct DayEntrySegment: Identifiable {
    let entry: Entry
    let day: DateInterval

    var id: Entry.ID { entry.id }
    var start: Date { max(entry.start, day.start) }
    var end: Date { min(entry.end, day.end) }
    var continuesFromPreviousDay: Bool { entry.start < day.start }
    var continuesIntoNextDay: Bool { entry.end > day.end }
}
