import Foundation

/// Parsed iCal event
struct ICalEvent {
    let uid: String
    let summary: String
    let description: String
    let startDate: Date
    let endDate: Date
    let location: String
}

/// Parser für iCal (.ics) Dateien von Buchungsportalen
final class ICalParser {

    enum ParseError: LocalizedError {
        case invalidData
        case noCalendarFound
        case invalidDateFormat(String)

        var errorDescription: String? {
            switch self {
            case .invalidData:
                return "Ungültige Kalenderdaten"
            case .noCalendarFound:
                return "Kein Kalender in den Daten gefunden"
            case .invalidDateFormat(let date):
                return "Ungültiges Datumsformat: \(date)"
            }
        }
    }

    /// Parst iCal-Daten und gibt Events zurück
    func parse(data: Data) throws -> [ICalEvent] {
        guard let content = String(data: data, encoding: .utf8) else {
            throw ParseError.invalidData
        }
        return try parse(string: content)
    }

    func parse(string: String) throws -> [ICalEvent] {
        let lines = unfoldLines(string)

        guard lines.contains(where: { $0.hasPrefix("BEGIN:VCALENDAR") }) else {
            throw ParseError.noCalendarFound
        }

        var events: [ICalEvent] = []
        var inEvent = false
        var eventLines: [String] = []

        for line in lines {
            if line == "BEGIN:VEVENT" {
                inEvent = true
                eventLines = []
            } else if line == "END:VEVENT" {
                inEvent = false
                if let event = parseEvent(from: eventLines) {
                    events.append(event)
                }
            } else if inEvent {
                eventLines.append(line)
            }
        }

        return events
    }

    /// iCal line unfolding: Zeilen die mit Leerzeichen/Tab beginnen gehören zur vorherigen Zeile
    private func unfoldLines(_ content: String) -> [String] {
        var result: [String] = []
        let rawLines = content.components(separatedBy: .newlines)

        for line in rawLines {
            if (line.hasPrefix(" ") || line.hasPrefix("\t")) && !result.isEmpty {
                let continuation = String(line.dropFirst())
                result[result.count - 1] += continuation
            } else {
                result.append(line)
            }
        }

        return result
    }

    private func parseEvent(from lines: [String]) -> ICalEvent? {
        var properties: [String: String] = [:]

        for line in lines {
            let (key, value) = parseProperty(line)
            // Nur den Basis-Key verwenden (ohne Parameter)
            let baseKey = key.components(separatedBy: ";").first ?? key
            properties[baseKey] = value
        }

        guard let uid = properties["UID"],
              let startStr = properties["DTSTART"],
              let endStr = properties["DTEND"] else {
            return nil
        }

        guard let startDate = parseDate(startStr),
              let endDate = parseDate(endStr) else {
            return nil
        }

        let summary = unescapeText(properties["SUMMARY"] ?? "Buchung")
        let description = unescapeText(properties["DESCRIPTION"] ?? "")
        let location = unescapeText(properties["LOCATION"] ?? "")

        return ICalEvent(
            uid: uid,
            summary: summary,
            description: description,
            startDate: startDate,
            endDate: endDate,
            location: location
        )
    }

    private func parseProperty(_ line: String) -> (key: String, value: String) {
        guard let colonIndex = line.firstIndex(of: ":") else {
            return (line, "")
        }
        let key = String(line[line.startIndex..<colonIndex])
        let value = String(line[line.index(after: colonIndex)...])
        return (key, value)
    }

    private func parseDate(_ string: String) -> Date? {
        let cleanString = string.trimmingCharacters(in: .whitespaces)

        // Format: 20240315T140000Z (UTC)
        let utcFormatter = DateFormatter()
        utcFormatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        utcFormatter.timeZone = TimeZone(identifier: "UTC")
        if let date = utcFormatter.date(from: cleanString) {
            return date
        }

        // Format: 20240315T140000 (lokal)
        let localFormatter = DateFormatter()
        localFormatter.dateFormat = "yyyyMMdd'T'HHmmss"
        if let date = localFormatter.date(from: cleanString) {
            return date
        }

        // Format: 20240315 (nur Datum - typisch für Ganztagesbuchungen)
        let dateOnlyFormatter = DateFormatter()
        dateOnlyFormatter.dateFormat = "yyyyMMdd"
        if let date = dateOnlyFormatter.date(from: cleanString) {
            return date
        }

        return nil
    }

    private func unescapeText(_ text: String) -> String {
        text.replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\,", with: ",")
            .replacingOccurrences(of: "\\;", with: ";")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    /// Extrahiert den Gastnamen aus Summary oder Description
    /// Verschiedene Portale verwenden unterschiedliche Formate
    static func extractGuestName(summary: String, description: String) -> String {
        // Airbnb: "Reserviert - Gastname"  oder "Reserved - Gastname"
        if summary.contains(" - ") {
            let parts = summary.components(separatedBy: " - ")
            if parts.count >= 2 {
                return parts[1].trimmingCharacters(in: .whitespaces)
            }
        }

        // Booking.com: "CLOSED - Gastname"
        if summary.uppercased().hasPrefix("CLOSED") {
            let cleaned = summary.replacingOccurrences(of: "CLOSED", with: "")
                .replacingOccurrences(of: "-", with: "")
                .trimmingCharacters(in: .whitespaces)
            if !cleaned.isEmpty { return cleaned }
        }

        // Wenn der Summary selbst ein Name zu sein scheint
        if !summary.lowercased().contains("reserved") &&
           !summary.lowercased().contains("blocked") &&
           !summary.lowercased().contains("not available") &&
           !summary.isEmpty {
            return summary
        }

        return ""
    }
}
