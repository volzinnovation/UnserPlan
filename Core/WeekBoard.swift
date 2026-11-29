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
}
