//
//  CalendarManager.swift
//  Names App
//
//  Reads Apple Calendar events and matches them to people.
//  Can create calendar events from follow-ups.
//

import Foundation
import EventKit
import UIKit
import Combine

class CalendarManager: ObservableObject {
    static let shared = CalendarManager()

    private let store = EKEventStore()
    @Published var authorized = false
    @Published var upcomingEvents: [MatchedEvent] = []

    struct MatchedEvent: Identifiable {
        let id: String
        let title: String
        let startDate: Date
        let endDate: Date
        let location: String?
        let matchedPersonIds: [UUID]
        let calendarColor: (r: CGFloat, g: CGFloat, b: CGFloat)?
    }

    private init() {
        checkAuthorization()
    }

    // MARK: - Authorization

    func checkAuthorization() {
        let status = EKEventStore.authorizationStatus(for: .event)
        switch status {
        case .fullAccess, .authorized:
            authorized = true
        default:
            authorized = false
        }
    }

    func requestAccess() async -> Bool {
        do {
            let granted = try await store.requestFullAccessToEvents()
            await MainActor.run {
                authorized = granted
            }
            return granted
        } catch {
            print("Calendar access error: \(error)")
            return false
        }
    }

    // MARK: - Fetch Events

    func fetchUpcomingEvents(people: [Person], days: Int = 14) {
        guard authorized else { return }

        let now = Date()
        guard let endDate = Calendar.current.date(byAdding: .day, value: days, to: now) else { return }

        let predicate = store.predicateForEvents(withStart: now, end: endDate, calendars: nil)
        let events = store.events(matching: predicate)

        let peopleNames = people.map { (id: $0.id, firstName: $0.name.components(separatedBy: " ").first?.lowercased() ?? "", fullName: $0.name.lowercased()) }

        var matched: [MatchedEvent] = []

        for event in events {
            let title = event.title ?? ""
            let titleLower = title.lowercased()

            // Match people by name appearing in event title
            // Use word-boundary matching to avoid "Dan" matching "Dance"
            var personMatches: [UUID] = []
            for person in peopleNames {
                // Always try full name first (most reliable)
                if containsWholeWord(titleLower, word: person.fullName) {
                    personMatches.append(person.id)
                    continue
                }
                // Only match first name if it's long enough (5+ chars) to avoid false positives
                if person.firstName.count >= 5 && containsWholeWord(titleLower, word: person.firstName) {
                    personMatches.append(person.id)
                }
            }

            // Also check attendees (these are actual people names, so match more loosely)
            if let attendees = event.attendees {
                for attendee in attendees {
                    let attendeeName = (attendee.name ?? "").lowercased()
                    guard !attendeeName.isEmpty else { continue }
                    for person in peopleNames {
                        if attendeeName.contains(person.fullName) ||
                           (person.firstName.count >= 4 && attendeeName.contains(person.firstName)) {
                            if !personMatches.contains(person.id) {
                                personMatches.append(person.id)
                            }
                        }
                    }
                }
            }

            var calColor: (CGFloat, CGFloat, CGFloat)? = nil
            if let cgColor = event.calendar.cgColor {
                let uiColor = UIColor(cgColor: cgColor)
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                calColor = (r, g, b)
            }

            matched.append(MatchedEvent(
                id: event.eventIdentifier ?? UUID().uuidString,
                title: title,
                startDate: event.startDate,
                endDate: event.endDate,
                location: event.location,
                matchedPersonIds: personMatches,
                calendarColor: calColor
            ))
        }

        // Sort by start date
        upcomingEvents = matched.sorted { $0.startDate < $1.startDate }
    }

    /// Events that match a specific person
    func events(for personId: UUID) -> [MatchedEvent] {
        return upcomingEvents.filter { $0.matchedPersonIds.contains(personId) }
    }

    // MARK: - Create Events

    func createEvent(title: String, startDate: Date, endDate: Date? = nil, notes: String? = nil) -> Bool {
        guard authorized else { return false }

        let event = EKEvent(eventStore: store)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate ?? Calendar.current.date(byAdding: .hour, value: 1, to: startDate)!
        event.notes = notes
        event.calendar = store.defaultCalendarForNewEvents

        do {
            try store.save(event, span: .thisEvent)
            return true
        } catch {
            print("Error creating event: \(error)")
            return false
        }
    }

    // MARK: - Helpers

    /// Check if a string contains a word as a whole word (not a substring of another word)
    /// "lunch with dan" contains whole word "dan" ✓
    /// "dance class" does NOT contain whole word "dan" ✗
    private func containsWholeWord(_ text: String, word: String) -> Bool {
        guard !word.isEmpty else { return false }
        // Use regex with word boundaries
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: word))\\b"
        return text.range(of: pattern, options: .regularExpression) != nil
    }
}
