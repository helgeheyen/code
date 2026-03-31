import Foundation
import UserNotifications

/// Service für lokale Push-Benachrichtigungen bei neuen Buchungen
final class NotificationService {

    /// Fordert die Berechtigung für Benachrichtigungen an
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
            return granted
        } catch {
            return false
        }
    }

    /// Prüft ob Benachrichtigungen erlaubt sind
    func isAuthorized() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus == .authorized
    }

    /// Sendet eine Benachrichtigung für eine neue Buchung
    /// Zeigt: Objekt, Wohnung, Zeitraum und Jahresauslastung (z.B. 122/365, 34%)
    func sendNewBookingNotification(
        booking: Booking,
        apartmentName: String,
        propertyName: String,
        occupancy: (bookedNights: Int, totalNights: Int, percentage: Int)
    ) async {
        guard await isAuthorized() else { return }

        let content = UNMutableNotificationContent()

        // Titel: Objekt + Wohnung
        if propertyName.isEmpty {
            content.title = "Neue Buchung: \(apartmentName)"
        } else {
            content.title = "\(propertyName) – \(apartmentName)"
        }

        // Subtitle: Portal
        content.subtitle = "Neue Buchung via \(booking.portalName)"

        // Body: Zeitraum + Auslastung
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .medium

        let checkInStr = formatter.string(from: booking.checkIn)
        let checkOutStr = formatter.string(from: booking.checkOut)

        var bodyLines: [String] = []

        if !booking.guestName.isEmpty {
            bodyLines.append("Gast: \(booking.guestName)")
        }

        bodyLines.append("\(checkInStr) – \(checkOutStr) (\(booking.nights) Nächte)")
        bodyLines.append("Auslastung: \(occupancy.bookedNights)/\(occupancy.totalNights) Nächte, \(occupancy.percentage)%")

        content.body = bodyLines.joined(separator: "\n")

        content.sound = .default
        content.categoryIdentifier = "NEW_BOOKING"

        content.userInfo = [
            "bookingId": booking.id.uuidString,
            "apartmentName": apartmentName,
            "propertyName": propertyName
        ]

        let request = UNNotificationRequest(
            identifier: "booking-\(booking.uid)",
            content: content,
            trigger: nil // Sofort senden
        )

        try? await UNUserNotificationCenter.current().add(request)
    }

    /// Sendet eine Erinnerung vor dem Check-in
    func scheduleCheckInReminder(
        booking: Booking,
        apartmentName: String,
        hoursBeforeCheckIn: Int = 24
    ) async {
        guard await isAuthorized() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Check-in morgen"

        if !booking.guestName.isEmpty {
            content.body = "\(booking.guestName) checkt morgen in \(apartmentName) ein"
        } else {
            content.body = "Check-in morgen in \(apartmentName)"
        }

        content.sound = .default
        content.categoryIdentifier = "CHECKIN_REMINDER"

        let triggerDate = booking.checkIn.addingTimeInterval(
            -Double(hoursBeforeCheckIn * 3600)
        )

        guard triggerDate > Date() else { return }

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: components,
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: "checkin-\(booking.uid)",
            content: content,
            trigger: trigger
        )

        try? await UNUserNotificationCenter.current().add(request)
    }

    /// Entfernt alle ausstehenden Benachrichtigungen
    func removeAllPendingNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Setzt den Badge-Zähler zurück
    func resetBadge() async {
        try? await UNUserNotificationCenter.current().setBadgeCount(0)
    }
}
