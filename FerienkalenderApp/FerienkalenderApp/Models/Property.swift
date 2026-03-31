import Foundation
import SwiftData

/// Ein Objekt/Immobilie, das mehrere Wohnungen enthalten kann
@Model
final class Property {
    var id: UUID
    var name: String
    var address: String
    var notes: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Apartment.property)
    var apartments: [Apartment]

    init(name: String, address: String = "", notes: String = "") {
        self.id = UUID()
        self.name = name
        self.address = address
        self.notes = notes
        self.createdAt = Date()
        self.apartments = []
    }

    var sortedApartments: [Apartment] {
        apartments.sorted { $0.name < $1.name }
    }

    var totalUpcomingBookings: Int {
        apartments.reduce(0) { $0 + $1.upcomingBookings.count }
    }
}
