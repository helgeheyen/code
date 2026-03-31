import Foundation
import SwiftData

/// Eine Ferienwohnung innerhalb eines Objekts
@Model
final class Apartment {
    var id: UUID
    var name: String
    var notes: String
    var createdAt: Date

    var property: Property?

    @Relationship(deleteRule: .cascade, inverse: \CalendarFeed.apartment)
    var calendarFeeds: [CalendarFeed]

    @Relationship(deleteRule: .cascade, inverse: \Booking.apartment)
    var bookings: [Booking]

    init(name: String, notes: String = "") {
        self.id = UUID()
        self.name = name
        self.notes = notes
        self.createdAt = Date()
        self.calendarFeeds = []
        self.bookings = []
    }

    var upcomingBookings: [Booking] {
        let now = Date()
        return bookings
            .filter { $0.checkOut >= now }
            .sorted { $0.checkIn < $1.checkIn }
    }

    var currentBooking: Booking? {
        let now = Date()
        return bookings.first { $0.checkIn <= now && $0.checkOut >= now }
    }

    var nextBooking: Booking? {
        let now = Date()
        return bookings
            .filter { $0.checkIn > now }
            .sorted { $0.checkIn < $1.checkIn }
            .first
    }

    /// Berechnet die Jahresauslastung: gebuchte Nächte im aktuellen Jahr
    var yearOccupancy: (bookedNights: Int, totalNights: Int, percentage: Int) {
        let calendar = Calendar.current
        let now = Date()
        let year = calendar.component(.year, from: now)

        guard let yearStart = calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
              let yearEnd = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else {
            return (0, 365, 0)
        }

        let totalNights = calendar.dateComponents([.day], from: yearStart, to: yearEnd).day ?? 365

        var bookedNights = 0
        for booking in bookings {
            // Nur den Teil zählen, der im aktuellen Jahr liegt
            let effectiveStart = max(booking.checkIn, yearStart)
            let effectiveEnd = min(booking.checkOut, yearEnd)
            if effectiveStart < effectiveEnd {
                let nights = calendar.dateComponents([.day], from: effectiveStart, to: effectiveEnd).day ?? 0
                bookedNights += nights
            }
        }

        let percentage = totalNights > 0 ? (bookedNights * 100) / totalNights : 0
        return (bookedNights, totalNights, percentage)
    }

    var occupancyText: String {
        let occ = yearOccupancy
        return "\(occ.bookedNights)/\(occ.totalNights) Nächte, \(occ.percentage)%"
    }
}
