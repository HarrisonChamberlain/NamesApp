//
//  JournalItem.swift
//  Names App
//
//  A bullet-point item within a prayer or revelation section,
//  with its own timestamped sub-notes for ongoing reflection.
//

import Foundation

// MARK: - Journal Item Note (sub-note on a single bullet)

struct JournalItemNote: Identifiable, Codable {
    let id: UUID
    var text: String
    var dateCreated: Date

    init(text: String) {
        self.id = UUID()
        self.text = text
        self.dateCreated = Date()
    }
}

// MARK: - Journal Item (a bullet point that can have notes)

struct JournalItem: Identifiable, Codable {
    let id: UUID
    var text: String
    var notes: [JournalItemNote]

    init(text: String, notes: [JournalItemNote] = []) {
        self.id = UUID()
        self.text = text
        self.notes = notes
    }
}
