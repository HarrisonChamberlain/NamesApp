//
//  SiriIntents.swift
//  Names App
//
//  Siri App Intents integration — "Hey Siri, log a name in Name Tag"
//  Uses existing OpenAI GPT pipeline to parse natural speech into person entries.
//

import AppIntents
import Foundation

// MARK: - Add Person Intent

struct AddPersonIntent: AppIntent {
    static var title: LocalizedStringResource = "Log a Name"
    static var description = IntentDescription("Add a person to Name Tag using natural language. Say who you met, where, and any details.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Details", description: "Describe who you met. For example: 'Met John at church, he's a developer, follow up about coffee next week'")
    var spokenDetails: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let apiKey = OpenAIConfig.getAPIKey()
        guard !apiKey.isEmpty && !apiKey.hasPrefix("YOUR_") else {
            return .result(dialog: "Please set your OpenAI API key in the Name Tag app settings first.")
        }

        let client = OpenAIClient(apiKey: apiKey)

        // Use the existing GPT extraction pipeline
        let personCards: [PersonCard]
        do {
            personCards = try await client.extractPersonCard(transcript: spokenDetails)
        } catch {
            return .result(dialog: "Sorry, I couldn't process that. Try again with something like 'Met Sarah at work, she's in marketing'.")
        }

        guard !personCards.isEmpty else {
            return .result(dialog: "I couldn't find any names in what you said. Try again?")
        }

        // Load existing data
        let people = DataPersistence.shared.loadPeople()
        let groups = DataPersistence.shared.loadGroups()
        var updatedPeople = people

        var savedNames: [String] = []

        for card in personCards {
            let trimmedName = card.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else { continue }

            // Try to match group
            let groupId = matchGroup(name: card.groupName, in: groups)

            // Check for existing person
            if let existingIndex = updatedPeople.firstIndex(where: {
                $0.name.localizedCaseInsensitiveCompare(trimmedName) == .orderedSame
            }) {
                // Update existing person
                var person = updatedPeople[existingIndex]

                // Append new notes
                let newNotes = formatNotes(from: card)
                if !newNotes.isEmpty {
                    if !person.notes.isEmpty {
                        person.notes += "\n\n"
                    }
                    person.notes += newNotes
                }

                if person.whereMet.isEmpty, let whereMet = card.whereMet, !whereMet.isEmpty {
                    person.whereMet = whereMet
                }

                if let gid = groupId {
                    person.groupId = gid
                }

                person.lastContacted = Date()
                updatedPeople[existingIndex] = person
                savedNames.append(trimmedName + " (updated)")
            } else {
                // Create new person
                let notes = formatNotes(from: card)
                let person = Person(
                    name: trimmedName,
                    notes: notes,
                    groupId: groupId,
                    whereMet: card.whereMet ?? "",
                    lastContacted: Date()
                )
                updatedPeople.append(person)
                savedNames.append(trimmedName)
            }
        }

        // Save
        DataPersistence.shared.savePeople(updatedPeople)

        let namesList = savedNames.joined(separator: ", ")
        if savedNames.count == 1 {
            return .result(dialog: "Got it! Saved \(namesList) to Name Tag.")
        } else {
            return .result(dialog: "Got it! Saved \(savedNames.count) people to Name Tag: \(namesList).")
        }
    }

    private func formatNotes(from card: PersonCard) -> String {
        var parts: [String] = []

        for fact in card.keyFacts where !fact.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parts.append("• \(fact)")
        }

        for followUp in card.followUps where !followUp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parts.append("→ \(followUp)")
        }

        let notes = card.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty {
            parts.append(notes)
        }

        return parts.joined(separator: "\n")
    }

    private func matchGroup(name: String?, in groups: [Group]) -> UUID? {
        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !name.isEmpty else { return nil }

        // Exact match
        if let match = groups.first(where: { $0.name.lowercased() == name }) {
            return match.id
        }

        // Contains match
        if let match = groups.first(where: {
            name.contains($0.name.lowercased()) || $0.name.lowercased().contains(name)
        }) {
            return match.id
        }

        return nil
    }
}

// MARK: - Quick Add Intent (just name + group)

struct QuickAddPersonIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick Add Name"
    static var description = IntentDescription("Quickly add a person's name to Name Tag")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Name")
    var name: String

    @Parameter(title: "Where Met", default: "")
    var whereMet: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return .result(dialog: "I need a name to save.")
        }

        var people = DataPersistence.shared.loadPeople()

        let person = Person(
            name: trimmedName,
            whereMet: whereMet.trimmingCharacters(in: .whitespacesAndNewlines),
            lastContacted: Date()
        )
        people.append(person)
        DataPersistence.shared.savePeople(people)

        return .result(dialog: "Saved \(trimmedName) to Name Tag!")
    }
}

// MARK: - App Shortcuts Provider

struct NameTagShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddPersonIntent(),
            phrases: [
                "Log a name in \(.applicationName)",
                "Add a person to \(.applicationName)",
                "I met someone new in \(.applicationName)",
                "Save a name in \(.applicationName)",
                "Remember a name in \(.applicationName)"
            ],
            shortTitle: "Log a Name",
            systemImageName: "person.badge.plus"
        )

        AppShortcut(
            intent: QuickAddPersonIntent(),
            phrases: [
                "Quick add a name to \(.applicationName)",
                "Quick save in \(.applicationName)"
            ],
            shortTitle: "Quick Add Name",
            systemImageName: "plus.circle"
        )
    }
}
