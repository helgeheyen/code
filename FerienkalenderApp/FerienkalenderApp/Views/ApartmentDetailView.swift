import SwiftUI
import SwiftData

/// Detailansicht einer Wohnung mit Buchungen und Kalenderfeeds
struct ApartmentDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var apartment: Apartment

    @State private var showAddCalendar = false
    @State private var selectedTab = 0
    @StateObject private var syncService = CalendarSyncService()

    var body: some View {
        Group {
            switch selectedTab {
            case 0:
                bookingsList
            case 1:
                ScrollView {
                    CalendarOverviewView(apartment: apartment)
                }
            default:
                feedsList
            }
        }
        .safeAreaInset(edge: .top) {
            Picker("Ansicht", selection: $selectedTab) {
                Text("Buchungen").tag(0)
                Text("Kalender").tag(1)
                Text("Feeds").tag(2)
            }
            .pickerStyle(.segmented)
            .padding()
            .background(.bar)
        }
        .navigationTitle(apartment.name)
        .toolbar(.visible, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showAddCalendar = true
                    } label: {
                        Label("Kalender-Feed hinzufügen", systemImage: "plus")
                    }
                    Button {
                        Task {
                            await syncService.syncAll(modelContext: modelContext)
                        }
                    } label: {
                        Label("Synchronisieren", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showAddCalendar) {
            AddCalendarFeedView(apartment: apartment)
        }
    }

    private var bookingsList: some View {
        List {
            if apartment.upcomingBookings.isEmpty {
                ContentUnavailableView {
                    Label("Keine Buchungen", systemImage: "calendar.badge.exclamationmark")
                } description: {
                    Text("Es gibt keine bevorstehenden Buchungen. Füge Kalender-Feeds hinzu und synchronisiere.")
                }
            } else {
                // Aktuelle Buchung
                if let current = apartment.currentBooking {
                    Section("Aktuelle Buchung") {
                        NavigationLink(destination: BookingDetailView(booking: current)) {
                            BookingRowView(booking: current)
                        }
                    }
                }

                // Bevorstehende Buchungen
                let upcoming = apartment.bookings
                    .filter { $0.isUpcoming }
                    .sorted { $0.checkIn < $1.checkIn }

                if !upcoming.isEmpty {
                    Section("Bevorstehende Buchungen") {
                        ForEach(upcoming) { booking in
                            NavigationLink(destination: BookingDetailView(booking: booking)) {
                                BookingRowView(booking: booking)
                            }
                        }
                    }
                }

                // Vergangene Buchungen
                let past = apartment.bookings
                    .filter { $0.isPast }
                    .sorted { $0.checkOut > $1.checkOut }
                    .prefix(10)

                if !past.isEmpty {
                    Section("Vergangene Buchungen") {
                        ForEach(Array(past)) { booking in
                            NavigationLink(destination: BookingDetailView(booking: booking)) {
                                BookingRowView(booking: booking)
                            }
                        }
                    }
                }
            }
        }
    }

    private var feedsList: some View {
        List {
            if apartment.calendarFeeds.isEmpty {
                ContentUnavailableView {
                    Label("Keine Kalender-Feeds", systemImage: "link.badge.plus")
                } description: {
                    Text("Füge iCal-URLs von Buchungsportalen hinzu (z.B. Airbnb, Booking.com, FeWo-direkt).")
                } actions: {
                    Button("Feed hinzufügen") {
                        showAddCalendar = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                ForEach(apartment.calendarFeeds) { feed in
                    CalendarFeedRowView(feed: feed)
                }
                .onDelete(perform: deleteFeeds)
            }
        }
    }

    private func deleteFeeds(at offsets: IndexSet) {
        let feeds = apartment.calendarFeeds
        for index in offsets {
            modelContext.delete(feeds[index])
        }
    }
}

struct CalendarFeedRowView: View {
    @Bindable var feed: CalendarFeed

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(feed.displayName)
                    .font(.headline)
                Spacer()
                PortalBadge(name: feed.portalName)
            }

            Text(feed.urlString)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack {
                Image(systemName: feed.lastSyncError != nil ? "exclamationmark.circle" : "checkmark.circle")
                    .foregroundStyle(feed.lastSyncError != nil ? .red : .green)
                    .font(.caption)
                Text(feed.syncStatusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Toggle("Aktiv", isOn: $feed.isActive)
                .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

struct PortalBadge: View {
    let name: String

    var body: some View {
        Text(name)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(portalColor.opacity(0.15))
            .foregroundStyle(portalColor)
            .clipShape(Capsule())
    }

    private var portalColor: Color {
        switch name.lowercased() {
        case "airbnb": return .pink
        case "booking.com", "booking": return .blue
        case "fewo-direkt", "vrbo": return .orange
        case "expedia": return .yellow
        default: return .gray
        }
    }
}
