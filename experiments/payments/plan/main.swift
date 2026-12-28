import Foundation

// Disposable executables for the two separate source sets. Synthetic dates only.
func seconds(_ date: Date) -> Int { Int(date.timeIntervalSince1970) }

#if BOARD
// Label the seven positions first. An absent local date gets an empty position.
// Compute day intervals only after mapping the nominal labels to local noon.
func slots(_ anchor: Date, zone: TimeZone) -> [DateInterval?] {
    var local = Calendar(identifier: .gregorian)
    local.timeZone = zone
    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(secondsFromGMT: 0)!
    let fields: Set<Calendar.Component> = [.year, .month, .day]
    let sameLabel = utc.date(from: local.dateComponents(fields, from: anchor))!
    let weekday = (utc.component(.weekday, from: sameLabel) + 5) % 7
    return (0..<7).map { index in
        let date = utc.date(byAdding: .day, value: index - weekday, to: sameLabel)!
        var label = utc.dateComponents(fields, from: date)
        label.hour = 12
        guard let noon = local.date(from: label),
              local.dateComponents(fields, from: noon) == utc.dateComponents(fields, from: date)
        else { return nil }
        return local.dateInterval(of: .day, for: noon)
    }
}

func check(_ interval: DateInterval?) -> [Int] {
    guard let day = interval else { return [] }
    let start = day.start, end = day.end
    func sample(_ name: String, _ a: Date, _ b: Date, _ key: String = "a") -> Entry {
        Entry(calendarID: key, title: name, start: a, end: b, allDay: false)
    }
    let board = WeekBoard([
        sample("point", start, start), sample("tomorrow", end, end),
        sample("earlier", start.addingTimeInterval(-1), start),
        sample("other", start, end, "b"),
        sample("cross", start.addingTimeInterval(-2), end.addingTimeInterval(2))
    ])
    let shown = board.segments(for: Person(name: "A", calendars: ["a"]), on: day)
    precondition(shown.map { $0.entry.title } == ["cross", "point"])
    precondition(shown[0].start == start && shown[0].end == end)
    precondition(shown[0].continuesFromPreviousDay && shown[0].continuesIntoNextDay)
    precondition(shown[1].start == start && shown[1].end == start)
    return [seconds(start), seconds(end)]
}
#endif

while let line = readLine() {
    let parts = line.split(separator: " ")
    let zone = TimeZone(identifier: String(parts[0]))!
    let anchor = Date(timeIntervalSince1970: Double(parts[1])!)
    #if BOARD
    let week = Week(anchor, zone: zone)
    let output = [week.days.map { check($0) }, slots(anchor, zone: zone).map(check)]
    #else
    let timeline = LocalDay.timeline(from: anchor, in: LocalDay.calendar(zone: zone))
    let output = timeline.map(seconds)
    #endif
    print(String(decoding: try JSONEncoder().encode(output), as: UTF8.self))
}
