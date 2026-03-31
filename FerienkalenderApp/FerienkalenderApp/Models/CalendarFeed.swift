import Foundation
import SwiftData

/// Ein iCal-Kalenderfeed von einem Buchungsportal (Airbnb, Booking.com, etc.)
@Model
final class CalendarFeed {
    var id: UUID
    var name: String
    var urlString: String
    var portalName: String
    var lastSyncDate: Date?
    var lastSyncError: String?
    var isActive: Bool
    var createdAt: Date

    var apartment: Apartment?

    init(name: String, urlString: String, portalName: String) {
        self.id = UUID()
        self.name = name
        self.urlString = urlString
        self.portalName = portalName
        self.isActive = true
        self.createdAt = Date()
    }

    var url: URL? {
        URL(string: urlString)
    }

    var displayName: String {
        if !name.isEmpty { return name }
        return portalName
    }

    var syncStatusText: String {
        if let error = lastSyncError {
            return "Fehler: \(error)"
        }
        if let lastSync = lastSyncDate {
            let formatter = RelativeDateTimeFormatter()
            formatter.locale = Locale(identifier: "de_DE")
            return "Synchronisiert \(formatter.localizedString(for: lastSync, relativeTo: Date()))"
        }
        return "Noch nicht synchronisiert"
    }
}
