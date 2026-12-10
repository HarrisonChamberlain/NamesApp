//
//  Group.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation

struct Group: Identifiable, Codable {
    let id: UUID
    var name: String
    let dateCreated: Date
    var color: String // Store color as hex string
    var pinnedNote: String? // Optional pinned note for the group
    
    init(name: String, color: String = "blue", pinnedNote: String? = nil) {
        self.id = UUID()
        self.name = name
        self.dateCreated = Date()
        self.color = color
        self.pinnedNote = pinnedNote
    }

    /// Full memberwise init (used for CloudKit reconstruction)
    init(id: UUID, name: String, dateCreated: Date, color: String, pinnedNote: String? = nil) {
        self.id = id
        self.name = name
        self.dateCreated = dateCreated
        self.color = color
        self.pinnedNote = pinnedNote
    }
}

