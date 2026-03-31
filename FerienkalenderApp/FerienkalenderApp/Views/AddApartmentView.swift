import SwiftUI

/// Formular zum Erstellen einer neuen Wohnung
struct AddApartmentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let property: Property

    @State private var name = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Wohnung") {
                    TextField("Name *", text: $name)
                        .textContentType(.name)
                    TextField("Notizen", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    Text("Jede Wohnung kann mehrere Kalender-Feeds von verschiedenen Buchungsportalen haben.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Neue Wohnung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Erstellen") {
                        createApartment()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func createApartment() {
        let apartment = Apartment(
            name: name.trimmingCharacters(in: .whitespaces),
            notes: notes.trimmingCharacters(in: .whitespaces)
        )
        apartment.property = property
        modelContext.insert(apartment)
        dismiss()
    }
}
