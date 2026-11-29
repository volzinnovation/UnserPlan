import EventKit
import SwiftUI

struct SourceCalendar: Identifiable {
    let id: String
    let name: String
    let account: String
}

@MainActor final class CalendarFeed: ObservableObject {
    private lazy var store = EKEventStore()
    @Published private(set) var access = EKAuthorizationStatus.notDetermined
    @Published private(set) var sources: [SourceCalendar] = []
    @Published private(set) var entries: [Entry] = []
    @Published var issue: String?

    func request() async {
        do { _ = try await store.requestFullAccessToEvents() }
        catch { issue = "Der Kalenderzugriff ist fehlgeschlagen. Bitte prüfe die Systemeinstellungen." }
    }

    func refresh(week: Week, columns: [Person], demo: Bool) {
        if demo {
            sources = (1...6).map { SourceCalendar(id: "demo-\($0)", name: "Beispiel \($0)", account: "Demo") }
            entries = sources.enumerated().map { index, source in
                let day = week.days[index == 2 ? 0 : index]
                let start = week.calendar.date(bySettingHour: 10, minute: 0, second: 0, of: day.start)!
                return Entry(calendarID: source.id, title: ["Probestunde", "Ausflug", "Werkstatt", "Leserunde", "Musik", "Spielenachmittag"][index], start: index == 1 ? day.start : start, end: index == 1 ? week.days[2].end : start.addingTimeInterval(3600), allDay: index == 1)
            }
            if let start = week.calendar.date(bySettingHour: 22, minute: 0, second: 0, of: week.days[3].start),
               let end = week.calendar.date(bySettingHour: 2, minute: 0, second: 0, of: week.days[4].start) {
                entries.append(Entry(calendarID: "demo-4", title: "Nachtfahrt", start: start, end: end, allDay: false))
            }
            return
        }
        access = EKEventStore.authorizationStatus(for: .event)
        guard access == .fullAccess else { sources = []; entries = []; return }
        let calendars = store.calendars(for: .event)
        sources = calendars.map { SourceCalendar(id: $0.calendarIdentifier, name: $0.title, account: $0.source.title) }
            .sorted { ($0.account, $0.name) < ($1.account, $1.name) }
        let ids = Set(columns.flatMap(\.calendars))
        let selected = calendars.filter { ids.contains($0.calendarIdentifier) }
        guard !selected.isEmpty else { entries = []; return }
        let query = store.predicateForEvents(withStart: week.start, end: week.end, calendars: selected)
        entries = store.events(matching: query).map {
            Entry(calendarID: $0.calendar.calendarIdentifier, title: $0.title ?? "Ohne Titel", start: $0.startDate, end: $0.endDate, allDay: $0.isAllDay)
        }.sorted { a, b in
            if a.allDay != b.allDay { return a.allDay }
            return (a.start, a.title) < (b.start, b.title)
        }
    }
}
