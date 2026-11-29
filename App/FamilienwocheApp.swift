import EventKit
import SwiftUI

@main struct FamilienwocheApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(DockDate.self) private var dockDate
    #endif
    var body: some Scene {
        WindowGroup { PlannerScreen() }
    }
}

struct PlannerScreen: View {
    @AppStorage("columns-v1") private var saved = Data()
    @State private var live = Layout()
    @State private var sample: Layout = {
        var layout = Layout()
        for i in layout.people.indices { layout.people[i].calendars = ["demo-\(i + 1)"] }
        layout.shared.calendars = ["demo-6"]
        return layout
    }()
    @State private var demo = false
    @State private var settings = false
    @State private var anchor = Date.now
    @State private var requesting = false
    @StateObject private var feed = CalendarFeed()
    @Environment(\.scenePhase) private var phase
    @Environment(\.timeZone) private var zone
    @Environment(\.locale) private var locale
    private var layout: Layout { demo ? sample : live }
    private var week: Week { Week(anchor, zone: zone) }
    private var dateFormat: Date.FormatStyle {
        Date.FormatStyle(locale: locale, calendar: week.calendar, timeZone: zone)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Unser Plan").font(.title.bold())
                Spacer()
                Button(demo ? "Demo beenden" : "Demo") { demo.toggle() }
                Button { settings = true } label: { Label("Spalten", systemImage: "slider.horizontal.3") }
            }
            HStack {
                Button { anchor = week.shifted(-1) } label: { Image(systemName: "chevron.left").accessibilityLabel("Vorherige Woche") }
                Text(week.start.formatted(dateFormat.day().month()) + " – " +
                     week.days[6].start.formatted(dateFormat.day().month().year()))
                    .font(.headline)
                Button { anchor = week.shifted(1) } label: { Image(systemName: "chevron.right").accessibilityLabel("Nächste Woche") }
                Spacer()
                Button("Heute") { anchor = .now }
            }
            if demo { Text("Demo · Fiktive Kalender").font(.subheadline).foregroundStyle(.secondary) }
            else if feed.access != .fullAccess {
                Text(feed.access == .restricted ? "Der Kalenderzugriff ist auf diesem Gerät eingeschränkt." : "Zur Anzeige benötigt Unser Plan Kalender-Vollzugriff. Änderungen erfolgen in Apple Kalender.")
                if feed.access == .denied || feed.access == .writeOnly {
                    Text("Unter Einstellungen › Datenschutz & Sicherheit › Kalender kannst du den Vollzugriff aktivieren.").font(.callout)
                }
                if feed.access == .notDetermined || feed.access == .writeOnly {
                    Button("Kalenderzugriff erlauben") {
                        requesting = true
                        Task { await feed.request(); requesting = false; refresh() }
                    }.disabled(requesting)
                }
            }
            if let issue = feed.issue, !demo { Text(issue).font(.callout) }
            if layout.columns.isEmpty { Button("Erste Spalte einrichten") { settings = true } }
            else {
                if demo || feed.access == .fullAccess {
                    if layout.columns.allSatisfy({ $0.calendars.isEmpty }) {
                        Button("Kalender den Spalten zuordnen") { settings = true }
                    } else if feed.entries.isEmpty { Text("Keine Termine in dieser Woche.").foregroundStyle(.secondary) }
                }
                PlannerBoard(
                    week: week, columns: layout.columns,
                    board: WeekBoard(feed.entries), dateFormat: dateFormat
                )
            }
            Spacer(minLength: 0)
        }
        .padding()
        .onAppear { if let value = try? JSONDecoder().decode(Layout.self, from: saved) { live = value }; refresh() }
        .onChange(of: live) { _, value in if let bytes = try? JSONEncoder().encode(value) { saved = bytes }; refresh() }
        .onChange(of: sample) { _, _ in refresh() }
        .onChange(of: anchor) { _, _ in refresh() }
        .onChange(of: demo) { _, _ in refresh() }
        .onChange(of: zone) { _, _ in refresh() }
        .onChange(of: phase) { _, state in if state == .active { refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in refresh() }
        .sheet(isPresented: $settings) { ColumnSettings(layout: demo ? $sample : $live, sources: feed.sources) }
    }

    private func refresh() { feed.refresh(week: week, columns: layout.columns, demo: demo) }

}

private struct PlannerBoard: View {
    let week: Week
    let columns: [Person]
    let board: WeekBoard
    let dateFormat: Date.FormatStyle

    @Namespace private var scrollSpace
    @ScaledMetric(relativeTo: .caption) private var dayWidth: CGFloat = 72
    @ScaledMetric(relativeTo: .subheadline) private var minimumColumnWidth: CGFloat = 142
    @ScaledMetric(relativeTo: .subheadline) private var minimumRowHeight: CGFloat = 50

    var body: some View {
        GeometryReader { viewport in
            let count = CGFloat(columns.count)
            let columnWidth = max(minimumColumnWidth, (viewport.size.width - dayWidth - count) / count)

            ScrollView([.horizontal, .vertical]) {
                Grid(alignment: .topLeading, horizontalSpacing: 1, verticalSpacing: 1) {
                    GridRow(alignment: .top) {
                        pinnedDateCell(tint: 0.12) {
                            Text("Tag").font(.caption.bold())
                        }
                        ForEach(columns) { column in
                            Text(column.name.isEmpty ? "Person" : column.name)
                                .font(.headline)
                                .lineLimit(2)
                                .padding(10)
                                .frame(width: columnWidth, alignment: .leading)
                                .frame(maxHeight: .infinity, alignment: .leading)
                                .background(.tint.opacity(0.12))
                                .background(.background)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("planner-person-heading")
                        }
                    }

                    ForEach(week.days, id: \.start) { day in
                        GridRow(alignment: .top) {
                            pinnedDateCell(tint: 0.05) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(day.start, format: dateFormat.weekday(.abbreviated))
                                        .font(.caption.bold())
                                    Text(day.start, format: dateFormat.day().month(.abbreviated))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(Text(day.start, format: dateFormat.weekday(.wide).day().month(.wide)))
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("planner-day-heading")
                            }

                            ForEach(columns) { column in
                                VStack(alignment: .leading, spacing: 9) {
                                    ForEach(board.segments(for: column, on: day)) { segment in
                                        event(segment)
                                    }
                                }
                                .padding(10)
                                .frame(width: columnWidth, alignment: .leading)
                                .frame(minHeight: minimumRowHeight, maxHeight: .infinity, alignment: .topLeading)
                                .background(.background)
                            }
                        }
                    }
                }
                .background(.primary.opacity(0.09))
            }
            .defaultScrollAnchor(.topLeading)
            .coordinateSpace(.named(scrollSpace))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private func pinnedDateCell<Content: View>(
        tint: Double,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let coordinateSpace = scrollSpace
        return content()
            .padding(10)
            .frame(width: dayWidth, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .background(.tint.opacity(tint))
            .background(.background)
            .overlay(alignment: .trailing) {
                Rectangle().fill(.primary.opacity(0.09)).frame(width: 1)
                    .accessibilityHidden(true)
            }
            .visualEffect { cell, geometry in
                cell.offset(x: max(0, -geometry.frame(in: .named(coordinateSpace)).minX))
            }
            .zIndex(1)
    }

    private func event(_ segment: DayEntrySegment) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Group {
                if segment.entry.allDay {
                    Text("Ganztägig")
                } else {
                    Text(timeLabel(for: segment))
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)

            Text(segment.entry.title)
                .font(.subheadline)

            if segment.continuesFromPreviousDay || segment.continuesIntoNextDay {
                HStack(spacing: 4) {
                    if segment.continuesFromPreviousDay {
                        Text("Fortsetzung")
                    }
                    if segment.continuesIntoNextDay {
                        Label("Weiter", systemImage: "arrow.turn.right.down")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func timeLabel(for segment: DayEntrySegment) -> String {
        let format = dateFormat.hour().minute()
        let start = segment.start.formatted(format)
        if segment.start == segment.end { return start }
        let end = segment.end == segment.day.end ? "24:00" : segment.end.formatted(format)
        return "\(start)–\(end)"
    }
}
