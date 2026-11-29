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
    private var layout: Layout { demo ? sample : live }
    private var week: Week { Week(anchor, zone: zone) }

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
                Text(week.start.formatted(.dateTime.day().month()) + " – " + week.days[6].start.formatted(.dateTime.day().month().year())).font(.headline)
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
                board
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

    private var board: some View {
        GeometryReader { geometry in
            let columns = layout.columns
            let width = max(142, (geometry.size.width - 6 * CGFloat(columns.count - 1)) / CGFloat(columns.count))
            let board = WeekBoard(feed.entries)
            ScrollView([.horizontal, .vertical]) {
                Grid(alignment: .topLeading, horizontalSpacing: 6, verticalSpacing: 5) {
                    GridRow {
                        ForEach(columns) { col in
                            Text(col.name.isEmpty ? "Person" : col.name).font(.headline)
                                .padding(8).frame(width: width, alignment: .leading).background(.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    ForEach(week.days, id: \.start) { day in
                        GridRow {
                            ForEach(columns) { col in
                                let events = board.entries(for: col, on: day)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(day.start, format: .dateTime.weekday(.abbreviated).day().month()).font(.caption.bold()).foregroundStyle(.secondary)
                                    if events.isEmpty { Text("—").foregroundStyle(.tertiary) }
                                    ForEach(events) { entry in
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(timeLabel(entry, day)).font(.caption.monospacedDigit())
                                            Text(entry.title).font(.subheadline)
                                        }.accessibilityElement(children: .combine)
                                    }
                                }
                                .padding(8).frame(width: width, alignment: .leading)
                                .frame(minHeight: 62, alignment: .topLeading)
                                .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                }
            }
        }
    }

    private func timeLabel(_ entry: Entry, _ day: DateInterval) -> String {
        if entry.allDay { return "Ganztägig" }
        let start = entry.start < day.start ? "Fortsetzung" : entry.start.formatted(date: .omitted, time: .shortened)
        let end = entry.end >= day.end ? (entry.end == day.end ? "24:00" : "weiter") : entry.end.formatted(date: .omitted, time: .shortened)
        return "\(start) – \(end)"
    }
}
