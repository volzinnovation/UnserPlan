import Foundation

enum LocalDay {
    static func calendar(zone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    static func nextBoundary(after date: Date, in calendar: Calendar) -> Date {
        calendar.dateInterval(of: .day, for: date)!.end
    }

    static func timeline(from now: Date, in calendar: Calendar, count: Int = 8) -> [Date] {
        guard count > 0 else { return [] }
        var dates = [now]
        for _ in 1..<count { dates.append(nextBoundary(after: dates.last!, in: calendar)) }
        return dates
    }
}
