import SwiftUI

/// Detailansicht einer einzelnen Buchung
struct BookingDetailView: View {
    @Bindable var booking: Booking

    var body: some View {
        List {
            // Status
            Section {
                HStack {
                    Text("Status")
                    Spacer()
                    Text(booking.statusText)
                        .foregroundStyle(statusColor)
                        .fontWeight(.medium)
                }
            }

            // Gast
            Section("Gast") {
                if !booking.guestName.isEmpty {
                    Label(booking.guestName, systemImage: "person.fill")
                }
                Label(booking.summary, systemImage: "text.quote")
            }

            // Zeitraum
            Section("Zeitraum") {
                HStack {
                    Label("Check-in", systemImage: "arrow.right.circle.fill")
                        .foregroundStyle(.green)
                    Spacer()
                    Text(formattedDate(booking.checkIn))
                }
                HStack {
                    Label("Check-out", systemImage: "arrow.left.circle.fill")
                        .foregroundStyle(.red)
                    Spacer()
                    Text(formattedDate(booking.checkOut))
                }
                HStack {
                    Label("Nächte", systemImage: "moon.fill")
                    Spacer()
                    Text("\(booking.nights)")
                        .fontWeight(.medium)
                }
            }

            // Portal
            Section("Quelle") {
                HStack {
                    Text("Portal")
                    Spacer()
                    PortalBadge(name: booking.portalName)
                }
                if booking.isNew {
                    HStack {
                        Label("Neue Buchung", systemImage: "bell.badge.fill")
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("Als gelesen markieren") {
                            booking.isNew = false
                        }
                        .font(.caption)
                    }
                }
            }

            // Notizen
            Section("Notizen") {
                TextField("Notizen hinzufügen...", text: $booking.notes, axis: .vertical)
                    .lineLimit(3...8)
            }
        }
        .navigationTitle("Buchungsdetails")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .tabBar)
        .onAppear {
            booking.isNew = false
        }
    }

    private var statusColor: Color {
        if booking.isCurrentlyActive { return .red }
        if booking.isUpcoming { return .green }
        return .gray
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
}
