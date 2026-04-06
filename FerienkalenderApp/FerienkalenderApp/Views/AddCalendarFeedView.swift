import SwiftUI

/// Formular zum Hinzufügen eines neuen Kalender-Feeds
struct AddCalendarFeedView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let apartment: Apartment

    @State private var name = ""
    @State private var urlString = ""
    @State private var selectedPortal = "Airbnb"
    @State private var customPortal = ""
    @State private var isValidating = false
    @State private var validationError: String?

    private let portals = ["Airbnb", "Booking.com", "FeWo-direkt", "VRBO", "Expedia", "Andere"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Portal") {
                    Picker("Buchungsportal", selection: $selectedPortal) {
                        ForEach(portals, id: \.self) { portal in
                            Text(portal).tag(portal)
                        }
                    }

                    if selectedPortal == "Andere" {
                        TextField("Portal-Name", text: $customPortal)
                    }
                }

                Section("Kalender-URL") {
                    TextField("iCal-URL *", text: $urlString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    TextField("Bezeichnung (optional)", text: $name)
                }

                Section {
                    portalHelpText
                }

                if let error = validationError {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Kalender-Feed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hinzufügen") {
                        addFeed()
                    }
                    .disabled(!isValid || isValidating)
                }
            }
        }
    }

    private var isValid: Bool {
        let trimmed = urlString.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, URL(string: trimmed) != nil else { return false }
        if selectedPortal == "Andere" && customPortal.trimmingCharacters(in: .whitespaces).isEmpty {
            return false
        }
        return true
    }

    private var portalName: String {
        selectedPortal == "Andere" ? customPortal.trimmingCharacters(in: .whitespaces) : selectedPortal
    }

    @ViewBuilder
    private var portalHelpText: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("So findest du die iCal-URL:")
                .font(.caption)
                .fontWeight(.medium)

            switch selectedPortal {
            case "Airbnb":
                Text("Airbnb > Kalender > Verfügbarkeit & Preise > iCal-Kalender exportieren")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case "Booking.com":
                Text("Booking.com Extranet > Raten & Verfügbarkeit > Kalender synchronisieren > iCal exportieren")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case "FeWo-direkt", "VRBO":
                Text("FeWo-direkt/VRBO > Kalender > Exportieren > iCal-Link kopieren")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            default:
                Text("Suche in deinem Buchungsportal nach der Option zum Exportieren des iCal-Kalenders.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func addFeed() {
        validationError = nil

        let feed = CalendarFeed(
            name: name.trimmingCharacters(in: .whitespaces),
            urlString: urlString.trimmingCharacters(in: .whitespaces),
            portalName: portalName
        )
        feed.apartment = apartment
        modelContext.insert(feed)
        try? modelContext.save()
        dismiss()
    }
}
