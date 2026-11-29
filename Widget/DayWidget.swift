import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry { let date: Date }

struct DaysProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { DayEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        completion(DayEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let dates = LocalDay.timeline(from: .now, in: LocalDay.calendar())
        completion(Timeline(entries: dates.map { DayEntry(date: $0) }, policy: .atEnd))
    }
}

@main struct DayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "UnserPlan.Tag", provider: DaysProvider()) { entry in
            DayFace(date: entry.date).containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Tagesblatt")
        .description("Wochentag und Datum vor dem Familienmotiv.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
