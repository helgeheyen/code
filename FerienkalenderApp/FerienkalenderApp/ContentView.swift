import SwiftUI
import SwiftData

/// Hauptansicht der App mit Tab-Navigation
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Booking.createdAt, order: .reverse) private var recentBookings: [Booking]

    var body: some View {
        TabView {
            PropertyListView()
                .tabItem {
                    Label("Objekte", systemImage: "building.2")
                }

            AllBookingsView()
                .tabItem {
                    Label("Buchungen", systemImage: "calendar")
                }
                .badge(newBookingsCount)

            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "chart.bar")
                }
        }
    }

    private var newBookingsCount: Int {
        recentBookings.filter(\.isNew).count
    }
}

/// Übersicht aller Buchungen über alle Wohnungen hinweg
struct AllBookingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Booking.checkIn) private var allBookings: [Booking]
    @StateObject private var syncService = CalendarSyncService()

    @State private var filter: BookingFilter = .upcoming

    enum BookingFilter: String, CaseIterable {
        case upcoming = "Bevorstehend"
        case current = "Aktuell"
        case past = "Vergangen"
        case all = "Alle"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Filter", selection: $filter) {
                        ForEach(BookingFilter.allCases, id: \.self) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .padding()
                }

                if filteredBookings.isEmpty {
                    ContentUnavailableView {
                        Label("Keine Buchungen", systemImage: "calendar.badge.exclamationmark")
                    } description: {
                        Text("Es gibt keine \(filter.rawValue.lowercased())en Buchungen.")
                    }
                } else {
                    ForEach(filteredBookings) { booking in
                        NavigationLink(destination: BookingDetailView(booking: booking)) {
                            HStack {
                                BookingRowView(booking: booking)
                                if let apartment = booking.apartment {
                                    Text(apartment.name)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(.quaternary)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Buchungen")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task {
                            await syncService.syncAll(modelContext: modelContext)
                        }
                    } label: {
                        if syncService.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
            .toolbar(.visible, for: .tabBar)
            .refreshable {
                await syncService.syncAll(modelContext: modelContext)
            }
        }
    }

    private var filteredBookings: [Booking] {
        switch filter {
        case .upcoming:
            return allBookings.filter(\.isUpcoming)
        case .current:
            return allBookings.filter(\.isCurrentlyActive)
        case .past:
            return allBookings.filter(\.isPast).reversed()
        case .all:
            return allBookings
        }
    }
}

/// Dashboard mit Statistiken
struct DashboardView: View {
    @Query private var properties: [Property]
    @Query private var apartments: [Apartment]
    @Query private var bookings: [Booking]
    @Query private var feeds: [CalendarFeed]

    var body: some View {
        NavigationStack {
            List {
                Section("Übersicht") {
                    StatRow(icon: "building.2", title: "Objekte", value: "\(properties.count)")
                    StatRow(icon: "door.left.hand.open", title: "Wohnungen", value: "\(apartments.count)")
                    StatRow(icon: "link", title: "Kalender-Feeds", value: "\(feeds.count)")
                }

                Section("Buchungen") {
                    StatRow(
                        icon: "calendar.badge.clock",
                        title: "Bevorstehend",
                        value: "\(bookings.filter(\.isUpcoming).count)",
                        color: .green
                    )
                    StatRow(
                        icon: "calendar.badge.checkmark",
                        title: "Aktuell belegt",
                        value: "\(bookings.filter(\.isCurrentlyActive).count)",
                        color: .red
                    )
                    StatRow(
                        icon: "bell.badge",
                        title: "Neue Buchungen",
                        value: "\(bookings.filter(\.isNew).count)",
                        color: .orange
                    )
                }

                Section("Belegung heute") {
                    ForEach(apartments) { apartment in
                        HStack {
                            Text(apartment.name)
                            Spacer()
                            if apartment.currentBooking != nil {
                                Label("Belegt", systemImage: "circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            } else {
                                Label("Frei", systemImage: "circle")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                }

                if !feeds.filter({ $0.lastSyncError != nil }).isEmpty {
                    Section("Sync-Probleme") {
                        ForEach(feeds.filter({ $0.lastSyncError != nil })) { feed in
                            VStack(alignment: .leading) {
                                Text(feed.displayName)
                                    .font(.subheadline)
                                Text(feed.lastSyncError ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Dashboard")
        }
    }
}

struct StatRow: View {
    let icon: String
    let title: String
    let value: String
    var color: Color = .primary

    var body: some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Text(value)
                .font(.headline)
                .foregroundStyle(color)
        }
    }
}
