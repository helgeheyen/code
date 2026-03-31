import SwiftUI
import SwiftData
import BackgroundTasks

@main
struct FerienkalenderApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([
                Property.self,
                Apartment.self,
                CalendarFeed.self,
                Booking.self
            ])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Datenbank konnte nicht initialisiert werden: \(error)")
        }

        // Background Task registrieren
        CalendarSyncService.registerBackgroundTask()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    // Benachrichtigungen beim Start anfragen
                    Task {
                        let service = NotificationService()
                        _ = await service.requestAuthorization()
                        await service.resetBadge()
                    }
                    // Background Sync planen
                    CalendarSyncService.scheduleBackgroundSync()
                }
        }
        .modelContainer(modelContainer)
    }
}
