//
//  GroupsViewModel.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation
import SwiftUI
import Combine

class GroupsViewModel: ObservableObject {
    @Published var groups: [Group] = []
    
    init() {
        // Migrate from UserDefaults if needed (one-time)
        DataPersistence.shared.migrateFromUserDefaultsIfNeeded()
        loadGroups()
        // Create default groups if none exist
        if groups.isEmpty {
            createDefaultGroups()
        }
    }
    
    func addGroup(name: String, color: String = "blue") {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        let group = Group(name: trimmedName, color: color)
        groups.append(group)
        saveGroups()
    }
    
    func deleteGroup(_ group: Group) {
        groups.removeAll { $0.id == group.id }
        saveGroups()
    }
    
    func updateGroup(_ group: Group, name: String? = nil, color: String? = nil, pinnedNote: String? = nil) {
        guard let index = groups.firstIndex(where: { $0.id == group.id }) else { return }
        
        var updatedGroup = group
        if let newName = name {
            updatedGroup.name = newName
        }
        if let newColor = color {
            updatedGroup.color = newColor
        }
        if pinnedNote != nil {
            updatedGroup.pinnedNote = pinnedNote
        }
        
        groups[index] = updatedGroup
        saveGroups()
    }
    
    func getGroup(by id: UUID?) -> Group? {
        guard let id = id else { return nil }
        return groups.first { $0.id == id }
    }
    
    private func createDefaultGroups() {
        let defaultGroups = [
            ("Church", "blue"),
            ("Social", "green"),
            ("Work", "orange"),
            ("Family", "purple")
        ]
        
        for (name, color) in defaultGroups {
            groups.append(Group(name: name, color: color))
        }
        saveGroups()
    }
    
    private func saveGroups() {
        DataPersistence.shared.saveGroups(groups)
    }
    
    private func loadGroups() {
        groups = DataPersistence.shared.loadGroups()
    }
}

