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
}
