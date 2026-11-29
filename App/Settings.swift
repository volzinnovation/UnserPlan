import SwiftUI

struct ColumnSettings: View {
    @Binding var layout: Layout
    let sources: [SourceCalendar]
    @Environment(\.dismiss) private var dismiss
    @State private var removal: Person?

    var body: some View {
        NavigationStack {
            List {
                Section("Personen") {
                    ForEach($layout.people) { $person in
                        DisclosureGroup(person.name.isEmpty ? "Person" : person.name) {
                            editor($person)
                            HStack {
                                Button("Nach vorn") { layout.move(person.id, by: -1) }
                                    .disabled(layout.people.first?.id == person.id)
                                Button("Nach hinten") { layout.move(person.id, by: 1) }
                                    .disabled(layout.people.last?.id == person.id)
                                Button(role: .destructive) { removal = person } label: {
                                    Image(systemName: "trash").accessibilityLabel("Spalte entfernen")
                                }
                            }.buttonStyle(.borderless)
                        }
                    }
                    Button("Person hinzufügen") { layout.add() }
                }
                Section("Gemeinsame Spalte") {
                    Toggle("Gemeinsam anzeigen", isOn: $layout.showsShared)
                    if layout.showsShared { editor($layout.shared) }
                }
            }
            .navigationTitle("Spalten")
            .toolbar { Button("Fertig") { dismiss() } }
            .confirmationDialog("Spalte entfernen?", isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }), presenting: removal) { person in
                Button("Spalte entfernen", role: .destructive) { layout.remove(person.id) }
            } message: { _ in Text("Die Zuordnung dieser Spalte wird gelöscht. Alle Termine bleiben in Apple Kalender.") }
        }
        #if os(macOS)
        .frame(minWidth: 430, minHeight: 500)
        #endif
    }

    @ViewBuilder func editor(_ person: Binding<Person>) -> some View {
        TextField("Spaltenname", text: person.name)
        if sources.isEmpty { Text("Keine Kalender verfügbar. Prüfe den Zugriff und die Kalenderkonten.").foregroundStyle(.secondary) }
        ForEach(sources) { source in
            Toggle(isOn: Binding(get: { person.wrappedValue.calendars.contains(source.id) }, set: { enabled in
                if enabled { person.wrappedValue.calendars.insert(source.id) }
                else { person.wrappedValue.calendars.remove(source.id) }
            })) { VStack(alignment: .leading) { Text(source.name); Text(source.account).font(.caption).foregroundStyle(.secondary) } }
        }
    }
}
