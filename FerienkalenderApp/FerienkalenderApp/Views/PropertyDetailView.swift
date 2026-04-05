import SwiftUI
import SwiftData

/// Detailansicht eines Objekts mit seinen Wohnungen
struct PropertyDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var property: Property

    @State private var showAddApartment = false
    @State private var showEditProperty = false
    @StateObject private var syncService = CalendarSyncService()

    var body: some View {
        List {
            // Objekt-Info
            Section("Objekt-Info") {
                if !property.address.isEmpty {
                    Label(property.address, systemImage: "mappin")
                }
                if !property.notes.isEmpty {
                    Text(property.notes)
                        .foregroundStyle(.secondary)
                }
                Label("\(property.apartments.count) Wohnungen", systemImage: "door.left.hand.open")
                Label("\(property.totalUpcomingBookings) bevorstehende Buchungen", systemImage: "calendar")
            }

            // Wohnungen
            Section("Wohnungen") {
                if property.sortedApartments.isEmpty {
                    Text("Noch keine Wohnungen hinzugefügt")
                        .foregroundStyle(.secondary)
                        .italic()
                } else {
                    ForEach(property.sortedApartments) { apartment in
                        NavigationLink(destination: ApartmentDetailView(apartment: apartment)) {
                            ApartmentRowView(apartment: apartment)
                        }
                    }
                    .onDelete(perform: deleteApartments)
                }
            }
        }
        .navigationTitle(property.name)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showAddApartment = true
                    } label: {
                        Label("Wohnung hinzufügen", systemImage: "plus")
                    }
                    Button {
                        showEditProperty = true
                    } label: {
                        Label("Objekt bearbeiten", systemImage: "pencil")
                    }
                    Button {
                        Task {
                            await syncService.syncAll(modelContext: modelContext)
                        }
                    } label: {
                        Label("Kalender synchronisieren", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .toolbar(.visible, for: .tabBar)
        .sheet(isPresented: $showAddApartment) {
            AddApartmentView(property: property)
        }
        .sheet(isPresented: $showEditProperty) {
            EditPropertyView(property: property)
        }
    }

    private func deleteApartments(at offsets: IndexSet) {
        let sorted = property.sortedApartments
        for index in offsets {
            modelContext.delete(sorted[index])
        }
    }
}

struct ApartmentRowView: View {
    let apartment: Apartment

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(apartment.name)
                .font(.headline)

            HStack(spacing: 12) {
                Label("\(apartment.calendarFeeds.count)", systemImage: "link")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let current = apartment.currentBooking {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(.red)
                            .frame(width: 8, height: 8)
                        Text("Belegt")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } else if let next = apartment.nextBooking {
                    let formatter = RelativeDateTimeFormatter()
                    Text("Nächste: \(next.checkIn, formatter: relativeDateFormatter)")
                        .font(.caption)
                        .foregroundStyle(.green)
                } else {
                    Text("Keine Buchungen")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var relativeDateFormatter: RelativeDateTimeFormatter {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "de_DE")
        return f
    }
}

struct EditPropertyView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var property: Property

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Name", text: $property.name)
                    TextField("Adresse", text: $property.address)
                    TextField("Notizen", text: $property.notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Objekt bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
