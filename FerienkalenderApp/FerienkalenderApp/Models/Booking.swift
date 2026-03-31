import Foundation
import SwiftData

/// Eine Buchung aus einem iCal-Kalendereintrag
@Model
final class Booking {
    var id: UUID
    var uid: String
    var summary: String
    var guestName: String
    var checkIn: Date
    var checkOut: Date
    var portalName: String
    var calendarFeedId: UUID
    var isNew: Bool
    var createdAt: Date
    var notes: String

    var apartment: Apartment?

    init(
        uid: String,
        summary: String,
        guestName: String = "",
        checkIn: Date,
        checkOut: Date,
        portalName: String,
        calendarFeedId: UUID
    ) {
        self.id = UUID()
        self.uid = uid
        self.summary = summary
        self.guestName = guestName
        self.checkIn = checkIn
        self.checkOut = checkOut
        self.portalName = portalName
        self.calendarFeedId = calendarFeedId
        self.isNew = true
        self.createdAt = Date()
        self.notes = ""
    }

    var nights: Int {
        Calendar.current.dateComponents([.day], from: checkIn, to: checkOut).day ?? 0
    }

    var isCurrentlyActive: Bool {
        let now = Date()
        return checkIn <= now && checkOut >= now
    }

    var isUpcoming: Bool {
        checkIn > Date()
    }

    var isPast: Bool {
        checkOut < Date()
    }

    var statusText: String {
        if isCurrentlyActive { return "Aktuell" }
        if isUpcoming { return "Bevorstehend" }
        return "Vergangen"
    }

    var dateRangeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .medium
        return "\(formatter.string(from: checkIn)) – \(formatter.string(from: checkOut))"
    }
}
