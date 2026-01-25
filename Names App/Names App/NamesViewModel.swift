//
//  NamesViewModel.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation
import SwiftUI
import Combine

class NamesViewModel: ObservableObject {
    @Published var people: [Person] = []
    
    init() {
        // Migrate from UserDefaults if needed (one-time)
        DataPersistence.shared.migrateFromUserDefaultsIfNeeded()
        loadPeople()
    }
    
    func addPerson(name: String, groupId: UUID? = nil) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        let person = Person(name: trimmedName, groupId: groupId)
        people.append(person)
        savePeople()
    }
    
    func people(in groupId: UUID?) -> [Person] {
        if let groupId = groupId {
            return people.filter { $0.groupId == groupId }
        } else {
            return people.filter { $0.groupId == nil }
        }
    }
    
    func allPeople() -> [Person] {
        return people
    }
    
    func favorites() -> [Person] {
        return people.filter { $0.isFavorite }
    }
    
    func searchPeople(query: String) -> [Person] {
        guard !query.isEmpty else { return people }
        let lowercasedQuery = query.lowercased()
        return people.filter { person in
            person.name.lowercased().contains(lowercasedQuery) ||
            person.notes.lowercased().contains(lowercasedQuery) ||
            person.whereMet.lowercased().contains(lowercasedQuery)
        }
    }
    
    func toggleFavorite(for person: Person) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }
        people[index].isFavorite.toggle()
        savePeople()
    }
    
    func updateLastContacted(for person: Person) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }
        people[index].lastContacted = Date()
        savePeople()
    }
    
    func peopleNotContactedRecently(days: Int = 30) -> [Person] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return people.filter { person in
            guard let lastContacted = person.lastContacted else { return true }
            return lastContacted < cutoffDate
        }
    }
    
    func deletePerson(at offsets: IndexSet) {
        let peopleToDelete = offsets.map { people[$0] }
        people.remove(atOffsets: offsets)
        
        // Delete associated photos
        for person in peopleToDelete {
            if let photoFileName = person.photoFileName {
                ImageManager.shared.deleteImage(fileName: photoFileName)
            }
        }
        
        savePeople()
    }
    
    func updatePerson(_ person: Person, name: String? = nil, notes: String? = nil, photo: UIImage? = nil, groupId: UUID?? = nil, whereMet: String? = nil, whenMet: Date? = nil, isFavorite: Bool? = nil) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }
        
        var updatedPerson = person
        
        if let newName = name {
            updatedPerson.name = newName
        }
        
        if let newNotes = notes {
            updatedPerson.notes = newNotes
        }
        
        // Handle groupId update - need to check if groupId was provided (not nil at outer level)
        // If provided, set it even if the inner value is nil (to remove from group)
        if case .some(let newGroupId) = groupId {
            updatedPerson.groupId = newGroupId
        }
        
        if let newWhereMet = whereMet {
            updatedPerson.whereMet = newWhereMet
        }
        
        if let newWhenMet = whenMet {
            updatedPerson.whenMet = newWhenMet
        }
        
        if let newIsFavorite = isFavorite {
            updatedPerson.isFavorite = newIsFavorite
        }
        
        if let newPhoto = photo {
            // Delete old photo if it exists
            if let oldFileName = person.photoFileName {
                ImageManager.shared.deleteImage(fileName: oldFileName)
            }
            
            // Save new photo
            if let fileName = ImageManager.shared.saveImage(newPhoto, for: person.id) {
                updatedPerson.photoFileName = fileName
            }
        }
        
        people[index] = updatedPerson
        savePeople()
    }
    
    func removePhoto(for person: Person) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }
        
        if let photoFileName = person.photoFileName {
            ImageManager.shared.deleteImage(fileName: photoFileName)
        }
        
        var updatedPerson = person
        updatedPerson.photoFileName = nil
        people[index] = updatedPerson
        savePeople()
    }
    
    func savePeople() {
        DataPersistence.shared.savePeople(people)
    }
    
    /// Moves all people from one group to another (used for merging groups)
    func movePeople(fromGroupId: UUID, toGroupId: UUID) {
        for index in people.indices {
            if people[index].groupId == fromGroupId {
                people[index].groupId = toGroupId
            }
        }
        savePeople()
    }
    
    private func loadPeople() {
        people = DataPersistence.shared.loadPeople()
    }
}

