import Foundation
import SwiftData
import BackgroundTasks

/// Service zum Synchronisieren der iCal-Kalenderfeeds
@MainActor
final class CalendarSyncService: ObservableObject {

    static let backgroundTaskIdentifier = "com.ferienkalender.app.calendarSync"

    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncErrors: [String] = []

    private let parser = ICalParser()
    private let notificationService = NotificationService()
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    /// Synchronisiert alle aktiven Kalenderfeeds
    func syncAll(modelContext: ModelContext) async {
        guard !isSyncing else { return }
        isSyncing = true
        syncErrors = []

        defer {
            isSyncing = false
            lastSyncDate = Date()
        }

        let descriptor = FetchDescriptor<CalendarFeed>(
            predicate: #Predicate { $0.isActive }
        )

        guard let feeds = try? modelContext.fetch(descriptor) else { return }

        for feed in feeds {
            await syncFeed(feed, modelContext: modelContext)
        }

        do {
            try modelContext.save()
        } catch {
            syncErrors.append("Speicherfehler: \(error.localizedDescription)")
        }
    }

    /// Synchronisiert einen einzelnen Kalenderfeed
    func syncFeed(_ feed: CalendarFeed, modelContext: ModelContext) async {
        guard let url = feed.url else {
            feed.lastSyncError = "Ungültige URL"
            return
        }

        do {
            let (data, response) = try await session.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                feed.lastSyncError = "HTTP Fehler: \(statusCode)"
                return
            }

            let events = try parser.parse(data: data)
            let newBookings = processEvents(
                events,
                for: feed,
                modelContext: modelContext
            )

            feed.lastSyncDate = Date()
            feed.lastSyncError = nil

            // Push-Benachrichtigungen für neue Buchungen
            for booking in newBookings {
                let apartment = feed.apartment
                let apartmentName = apartment?.name ?? "Unbekannt"
                let propertyName = apartment?.property?.name ?? ""
                let occupancy = apartment?.yearOccupancy ?? (0, 365, 0)
                await notificationService.sendNewBookingNotification(
                    booking: booking,
                    apartmentName: apartmentName,
                    propertyName: propertyName,
                    occupancy: occupancy
                )
            }

        } catch {
            feed.lastSyncError = error.localizedDescription
            syncErrors.append("\(feed.displayName): \(error.localizedDescription)")
        }
    }

    /// Verarbeitet geparste Events und erstellt/aktualisiert Buchungen
    private func processEvents(
        _ events: [ICalEvent],
        for feed: CalendarFeed,
        modelContext: ModelContext
    ) -> [Booking] {
        guard let apartment = feed.apartment else { return [] }

        // Bestehende Buchungen für diesen Feed laden
        let feedId = feed.id
        let descriptor = FetchDescriptor<Booking>(
            predicate: #Predicate { $0.calendarFeedId == feedId }
        )
        let existingBookings = (try? modelContext.fetch(descriptor)) ?? []
        let existingUIDs = Set(existingBookings.map(\.uid))

        var newBookings: [Booking] = []

        // Schutz: Wenn der Feed keine Events liefert, bestehende Buchungen nicht löschen
        // (kann passieren bei Server-Problemen oder temporär leeren Feeds)
        if events.isEmpty && !existingBookings.isEmpty {
            return []
        }

        for event in events {
            if existingUIDs.contains(event.uid) {
                // Bestehende Buchung aktualisieren
                if let existing = existingBookings.first(where: { $0.uid == event.uid }) {
                    existing.summary = event.summary
                    existing.checkIn = event.startDate
                    existing.checkOut = event.endDate
                    existing.guestName = ICalParser.extractGuestName(
                        summary: event.summary,
                        description: event.description
                    )
                }
            } else {
                // Neue Buchung erstellen
                let guestName = ICalParser.extractGuestName(
                    summary: event.summary,
                    description: event.description
                )

                let booking = Booking(
                    uid: event.uid,
                    summary: event.summary,
                    guestName: guestName,
                    checkIn: event.startDate,
                    checkOut: event.endDate,
                    portalName: feed.portalName,
                    calendarFeedId: feed.id
                )
                booking.apartment = apartment
                modelContext.insert(booking)
                newBookings.append(booking)
            }
        }

        // Gelöschte Buchungen entfernen (nicht mehr im Feed vorhanden)
        let currentUIDs = Set(events.map(\.uid))
        for existing in existingBookings {
            if !currentUIDs.contains(existing.uid) {
                modelContext.delete(existing)
            }
        }

        return newBookings
    }

    /// Registriert den Background Task für periodische Synchronisation
    static func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: backgroundTaskIdentifier,
            using: nil
        ) { task in
            guard let bgTask = task as? BGAppRefreshTask else { return }
            handleBackgroundTask(bgTask)
        }
    }

    /// Plant den nächsten Background-Sync
    static func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 Minuten
        try? BGTaskScheduler.shared.submit(request)
    }

    private static func handleBackgroundTask(_ task: BGAppRefreshTask) {
        scheduleBackgroundSync()

        let syncTask = Task { @MainActor in
            let container = try ModelContainer(for: Property.self, Apartment.self, CalendarFeed.self, Booking.self)
            let context = container.mainContext
            let service = CalendarSyncService()
            await service.syncAll(modelContext: context)
        }

        task.expirationHandler = {
            syncTask.cancel()
        }

        Task {
            _ = await syncTask.result
            task.setTaskCompleted(success: true)
        }
    }
}
