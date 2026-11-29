import SwiftUI

struct DayFace: View {
    let date: Date

    var body: some View {
        GeometryReader { box in
            let w = box.size.width
            let h = box.size.height
            let calendar = LocalDay.calendar()
            let weekday = date.formatted(Date.FormatStyle(calendar: calendar, timeZone: calendar.timeZone).weekday(.abbreviated))
            ZStack {
                Image("DayPaper").resizable().accessibilityHidden(true)
                Text(weekday.replacingOccurrences(of: ".", with: ""))
                    .font(.system(size: h * 0.168, weight: .bold))
                    .foregroundStyle(Color(red: 0.780, green: 0.192, blue: 0.255))
                    .position(x: w / 2, y: h * 0.166)
                Text(String(calendar.component(.day, from: date)))
                    .font(.system(size: min(w, h) * 0.203, weight: .bold))
                    .foregroundStyle(.white)
                    .position(x: w / 2, y: h * 0.714)
            }.accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month(.wide)))
        }
    }
}
