//
//  Prayer.swift
//  Names App
//
//  Prayer journal — structured entries with customizable prompts
//  and bullet-point items under each.
//

import Foundation

// MARK: - Prayer Prompt (customizable template)

struct PrayerPrompt: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var icon: String
    var sortOrder: Int

    init(title: String, icon: String, sortOrder: Int) {
        self.id = UUID()
        self.title = title
        self.icon = icon
        self.sortOrder = sortOrder
    }

    static let defaults: [PrayerPrompt] = [
        PrayerPrompt(title: "Who are you praying for?", icon: "person.2.fill", sortOrder: 0),
        PrayerPrompt(title: "What are you praying for?", icon: "hands.sparkles", sortOrder: 1),
        PrayerPrompt(title: "What are you grateful for?", icon: "heart.fill", sortOrder: 2),
        PrayerPrompt(title: "What questions do you have for the Lord?", icon: "questionmark.bubble", sortOrder: 3),
        PrayerPrompt(title: "Daily Repentance", icon: "arrow.triangle.2.circlepath", sortOrder: 4),
        PrayerPrompt(title: "What will you do differently today?", icon: "figure.walk.motion", sortOrder: 5),
        PrayerPrompt(title: "What impressions did you receive?", icon: "light.beacon.min", sortOrder: 6),
        PrayerPrompt(title: "What scripture stood out to you?", icon: "book.fill", sortOrder: 7),
        PrayerPrompt(title: "What do you feel God is teaching you?", icon: "lightbulb.fill", sortOrder: 8),
        PrayerPrompt(title: "Any general impressions?", icon: "sparkles", sortOrder: 9),
        PrayerPrompt(title: "Is there an action you feel prompted to take?", icon: "arrow.right.circle", sortOrder: 10),
    ]
}

// MARK: - Prayer Section (one prompt's bullet items within a prayer)

struct PrayerSection: Identifiable, Codable {
    let id: UUID
    var promptId: UUID
    var promptTitle: String   // Snapshot of the prompt title at time of entry
    var items: [JournalItem]

    init(promptId: UUID, promptTitle: String, items: [JournalItem] = []) {
        self.id = UUID()
        self.promptId = promptId
        self.promptTitle = promptTitle
        self.items = items
    }

    /// Convenience init from plain strings (used in add views)
    init(promptId: UUID, promptTitle: String, strings: [String]) {
        self.id = UUID()
        self.promptId = promptId
        self.promptTitle = promptTitle
        self.items = strings.map { JournalItem(text: $0) }
    }

    var hasContent: Bool {
        !items.isEmpty
    }

    // Backward-compatible decoding: items may be [String] or [JournalItem]
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        promptId = try container.decode(UUID.self, forKey: .promptId)
        promptTitle = try container.decode(String.self, forKey: .promptTitle)

        if let journalItems = try? container.decode([JournalItem].self, forKey: .items) {
            items = journalItems
        } else if let strings = try? container.decode([String].self, forKey: .items) {
            items = strings.map { JournalItem(text: $0) }
        } else {
            items = []
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, promptId, promptTitle, items
    }
}

// MARK: - Prayer Note (timestamped update)

struct PrayerNote: Identifiable, Codable {
    let id: UUID
    var text: String
    var dateCreated: Date

    init(text: String) {
        self.id = UUID()
        self.text = text
        self.dateCreated = Date()
    }
}

// MARK: - Prayer (journal entry)

struct Prayer: Identifiable, Codable {
    let id: UUID
    var sections: [PrayerSection]
    var notes: [PrayerNote]
    var personIds: [UUID]
    var dateCreated: Date
    var isAnswered: Bool
    var answeredDate: Date?
    var answeredNote: String

    init(
        sections: [PrayerSection] = [],
        notes: [PrayerNote] = [],
        personIds: [UUID] = [],
        isAnswered: Bool = false,
        answeredNote: String = ""
    ) {
        self.id = UUID()
        self.sections = sections
        self.notes = notes
        self.personIds = personIds
        self.dateCreated = Date()
        self.isAnswered = isAnswered
        self.answeredDate = nil
        self.answeredNote = answeredNote
    }

    var hasContent: Bool {
        sections.contains { $0.hasContent }
    }

    // MARK: - Backward-compatible decoding

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        dateCreated = try container.decode(Date.self, forKey: .dateCreated)
        isAnswered = try container.decodeIfPresent(Bool.self, forKey: .isAnswered) ?? false
        answeredDate = try container.decodeIfPresent(Date.self, forKey: .answeredDate)
        answeredNote = try container.decodeIfPresent(String.self, forKey: .answeredNote) ?? ""
        sections = try container.decodeIfPresent([PrayerSection].self, forKey: .sections) ?? []
        notes = try container.decodeIfPresent([PrayerNote].self, forKey: .notes) ?? []

        if let ids = try container.decodeIfPresent([UUID].self, forKey: .personIds) {
            personIds = ids
        } else if let singleId = try container.decodeIfPresent(UUID.self, forKey: .personId) {
            personIds = [singleId]
        } else {
            personIds = []
        }

        // Migrate old freeform text
        if let oldText = try container.decodeIfPresent(String.self, forKey: .text),
           !oldText.isEmpty, sections.isEmpty {
            sections = [PrayerSection(promptId: UUID(), promptTitle: "Prayer", strings: [oldText])]
        }

        // Migrate old structured fields
        if sections.isEmpty {
            var migrated: [PrayerSection] = []
            if let people = try container.decodeIfPresent([String].self, forKey: .prayingForPeople), !people.isEmpty {
                migrated.append(PrayerSection(promptId: UUID(), promptTitle: "Who are you praying for?", strings: people))
            }
            if let things = try container.decodeIfPresent([String].self, forKey: .prayingForThings), !things.isEmpty {
                migrated.append(PrayerSection(promptId: UUID(), promptTitle: "What are you praying for?", strings: things))
            }
            if let grat = try container.decodeIfPresent([String].self, forKey: .gratitude), !grat.isEmpty {
                migrated.append(PrayerSection(promptId: UUID(), promptTitle: "What are you grateful for?", strings: grat))
            }
            sections = migrated
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, sections, notes, personIds, dateCreated, isAnswered, answeredDate, answeredNote
        case personId, text, prayingForPeople, prayingForThings, gratitude // legacy
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(sections, forKey: .sections)
        try container.encode(notes, forKey: .notes)
        try container.encode(personIds, forKey: .personIds)
        try container.encode(dateCreated, forKey: .dateCreated)
        try container.encode(isAnswered, forKey: .isAnswered)
        try container.encodeIfPresent(answeredDate, forKey: .answeredDate)
        try container.encode(answeredNote, forKey: .answeredNote)
    }
}
