import SwiftUI

/// Zeile für eine Buchung in der Liste
struct BookingRowView: View {
    let booking: Booking

    var body: some View {
        HStack(spacing: 12) {
            // Status-Indikator
            VStack(spacing: 2) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)
                if booking.isNew {
                    Text("NEU")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.orange)
                }
            }
            .frame(width: 24)

            // Check-in Datum
            VStack(spacing: 2) {
                Text(dayString)
                    .font(.title2)
                    .fontWeight(.bold)
                Text(monthString)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 44)

            // Buchungsdetails
            VStack(alignment: .leading, spacing: 3) {
                if !booking.guestName.isEmpty {
                    Text(booking.guestName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                } else {
                    Text(booking.summary)
                        .font(.subheadline)
                        .lineLimit(1)
                }

                Text(booking.dateRangeText)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Label("\(booking.nights) Nächte", systemImage: "moon.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    PortalBadge(name: booking.portalName)
                }
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var statusColor: Color {
        if booking.isCurrentlyActive { return .red }
        if booking.isUpcoming { return .green }
        return .gray
    }

    private var dayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd"
        return formatter.string(from: booking.checkIn)
    }

    private var monthString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateFormat = "MMM"
        return formatter.string(from: booking.checkIn)
    }
}
