import SwiftUI
import SwiftData

/// Hauptansicht: Liste aller Objekte/Immobilien
struct PropertyListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Property.name) private var properties: [Property]
    @StateObject private var syncService = CalendarSyncService()

    @State private var showAddProperty = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if properties.isEmpty {
                    emptyStateView
                } else {
                    propertyList
                }
            }
            .navigationTitle("Meine Objekte")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddProperty = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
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
                    .disabled(syncService.isSyncing)
                }
            }
            .sheet(isPresented: $showAddProperty) {
                AddPropertyView()
            }
            .refreshable {
                await syncService.syncAll(modelContext: modelContext)
            }
        }
    }

    private var propertyList: some View {
        List {
            if syncService.isSyncing {
                Section {
                    HStack {
                        ProgressView()
                            .padding(.trailing, 8)
                        Text("Synchronisiere Kalender...")
                            .foregroundStyle(.secondary)
                    }
                }
            }

            ForEach(properties) { property in
                NavigationLink(destination: PropertyDetailView(property: property)) {
                    PropertyRowView(property: property)
                }
            }
            .onDelete(perform: deleteProperties)
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("Keine Objekte", systemImage: "building.2")
        } description: {
            Text("Füge dein erstes Objekt hinzu, um Ferienwohnungen und deren Buchungskalender zu verwalten.")
        } actions: {
            Button("Objekt hinzufügen") {
                showAddProperty = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func deleteProperties(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(properties[index])
        }
    }
}

struct PropertyRowView: View {
    let property: Property

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(property.name)
                .font(.headline)

            if !property.address.isEmpty {
                Text(property.address)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Label("\(property.apartments.count)", systemImage: "door.left.hand.open")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if property.totalUpcomingBookings > 0 {
                    Label("\(property.totalUpcomingBookings) Buchungen", systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
