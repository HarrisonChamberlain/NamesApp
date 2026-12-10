//
//  Revelation.swift
//  Names App
//
//  Personal revelation journal — impressions, scriptures,
//  teachings, and promptings with customizable prompts.
//

import Foundation

// MARK: - Revelation Prompt (customizable template)

struct RevelationPrompt: Identifiable, Codable, Equatable {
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

    static let defaults: [RevelationPrompt] = [
        RevelationPrompt(title: "What impressions did you receive?", icon: "light.beacon.min", sortOrder: 0),
        RevelationPrompt(title: "What scriptures stood out to you?", icon: "book.fill", sortOrder: 1),
        RevelationPrompt(title: "What do you feel God is teaching you?", icon: "lightbulb.fill", sortOrder: 2),
        RevelationPrompt(title: "What should you do about it?", icon: "arrow.right.circle", sortOrder: 3),
        RevelationPrompt(title: "Questions to ask myself", icon: "questionmark.bubble", sortOrder: 4),
    ]
}

// MARK: - Revelation Section

struct RevelationSection: Identifiable, Codable {
    let id: UUID
    var promptId: UUID
    var promptTitle: String
    var items: [JournalItem]

    init(promptId: UUID, promptTitle: String, items: [JournalItem] = []) {
        self.id = UUID()
        self.promptId = promptId
        self.promptTitle = promptTitle
        self.items = items
    }

    /// Convenience init from plain strings
    init(promptId: UUID, promptTitle: String, strings: [String]) {
        self.id = UUID()
        self.promptId = promptId
        self.promptTitle = promptTitle
        self.items = strings.map { JournalItem(text: $0) }
    }

    var hasContent: Bool {
        !items.isEmpty
    }

    // Backward-compatible decoding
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

// MARK: - Revelation Note (timestamped update)

struct RevelationNote: Identifiable, Codable {
    let id: UUID
    var text: String
    var dateCreated: Date

    init(text: String) {
        self.id = UUID()
        self.text = text
        self.dateCreated = Date()
    }
}

// MARK: - Revelation (journal entry)

struct Revelation: Identifiable, Codable {
    let id: UUID
    var sections: [RevelationSection]
    var notes: [RevelationNote]
    var dateCreated: Date
    var answerReceived: Bool
    var answerDate: Date?
    var answerNote: String

    init(
        sections: [RevelationSection] = [],
        notes: [RevelationNote] = [],
        answerReceived: Bool = false,
        answerNote: String = ""
    ) {
        self.id = UUID()
        self.sections = sections
        self.notes = notes
        self.dateCreated = Date()
        self.answerReceived = answerReceived
        self.answerDate = nil
        self.answerNote = answerNote
    }

    var hasContent: Bool {
        sections.contains { $0.hasContent }
    }
}
