import SwiftUI

/// Kalender-Übersicht mit monatsweiser Darstellung der Belegung
struct CalendarOverviewView: View {
    let apartment: Apartment

    @State private var displayedMonth = Date()

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: 0) {
            // Monatsnavigation
            HStack {
                Button {
                    moveMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3)
                }

                Spacer()

                Text(monthYearString)
                    .font(.headline)

                Spacer()

                Button {
                    moveMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.title3)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Wochentage
            HStack(spacing: 0) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 4)

            // Kalender-Grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 2) {
                // Leere Tage am Anfang
                ForEach(0..<leadingEmptyDays, id: \.self) { _ in
                    Text("")
                        .frame(height: 40)
                }

                // Tage des Monats
                ForEach(daysInMonth, id: \.self) { day in
                    DayCellView(
                        day: day,
                        bookings: bookingsForDay(day),
                        isToday: calendar.isDateInToday(day)
                    )
                }
            }
            .padding(.horizontal, 4)

            // Legende
            HStack(spacing: 16) {
                LegendItem(color: .red, text: "Belegt")
                LegendItem(color: .green, text: "Check-in")
                LegendItem(color: .orange, text: "Check-out")
            }
            .font(.caption2)
            .padding()

            Spacer()
        }
    }

    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: displayedMonth)
    }

    private var weekdaySymbols: [String] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        // Montag-basierte Woche
        var symbols = formatter.veryShortWeekdaySymbols ?? []
        if !symbols.isEmpty {
            let sunday = symbols.removeFirst()
            symbols.append(sunday)
        }
        return symbols
    }

    private var leadingEmptyDays: Int {
        guard let firstDay = daysInMonth.first else { return 0 }
        let weekday = calendar.component(.weekday, from: firstDay)
        // Montag = 0, Dienstag = 1, ..., Sonntag = 6
        return (weekday + 5) % 7
    }

    private var daysInMonth: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: displayedMonth),
              let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: displayedMonth)) else {
            return []
        }

        return range.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: firstOfMonth)
        }
    }

    private func bookingsForDay(_ date: Date) -> [Booking] {
        apartment.bookings.filter { booking in
            let startOfDay = calendar.startOfDay(for: date)
            let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
            return booking.checkIn < endOfDay && booking.checkOut > startOfDay
        }
    }

    private func moveMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = newMonth
        }
    }
}

struct DayCellView: View {
    let day: Date
    let bookings: [Booking]
    let isToday: Bool

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: 1) {
            Text("\(calendar.component(.day, from: day))")
                .font(.caption)
                .fontWeight(isToday ? .bold : .regular)
                .foregroundStyle(isToday ? .white : .primary)
                .frame(width: 28, height: 28)
                .background {
                    if isToday {
                        Circle().fill(.blue)
                    }
                }

            if !bookings.isEmpty {
                HStack(spacing: 2) {
                    ForEach(bookings.prefix(3)) { booking in
                        Circle()
                            .fill(dotColor(for: booking))
                            .frame(width: 5, height: 5)
                    }
                }
            }
        }
        .frame(height: 40)
        .frame(maxWidth: .infinity)
        .background(backgroundColor)
        .cornerRadius(4)
    }

    private var backgroundColor: Color {
        if bookings.isEmpty { return .clear }
        return .red.opacity(0.1)
    }

    private func dotColor(for booking: Booking) -> Color {
        let startOfDay = calendar.startOfDay(for: day)
        let bookingStart = calendar.startOfDay(for: booking.checkIn)
        let bookingEnd = calendar.startOfDay(for: booking.checkOut)

        if bookingStart == startOfDay { return .green }
        if bookingEnd == startOfDay { return .orange }
        return .red
    }
}

struct LegendItem: View {
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
        }
    }
}
