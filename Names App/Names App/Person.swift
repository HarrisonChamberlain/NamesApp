//
//  Person.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation

struct Person: Identifiable, Codable {
    let id: UUID
    var name: String
    let dateAdded: Date
    var photoFileName: String?
    var notes: String
    var groupId: UUID?
    var isFavorite: Bool
    var whereMet: String
    var whenMet: Date?
    var lastContacted: Date?
    
    init(name: String, photoFileName: String? = nil, notes: String = "", groupId: UUID? = nil, isFavorite: Bool = false, whereMet: String = "", whenMet: Date? = nil, lastContacted: Date? = nil) {
        self.id = UUID()
        self.name = name
        self.dateAdded = Date()
        self.photoFileName = photoFileName
        self.notes = notes
        self.groupId = groupId
        self.isFavorite = isFavorite
        self.whereMet = whereMet
        self.whenMet = whenMet
        self.lastContacted = lastContacted
    }
}

