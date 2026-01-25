//
//  DataPersistence.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation

class DataPersistence {
    static let shared = DataPersistence()
    
    private let documentsDirectory: URL
    
    private init() {
        documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    // MARK: - People Data
    
    func savePeople(_ people: [Person]) {
        let fileURL = documentsDirectory.appendingPathComponent("people.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(people)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(people.count) people to \(fileURL.path)")
        } catch {
            print("❌ Error saving people: \(error)")
        }
    }
    
    func loadPeople() -> [Person] {
        let fileURL = documentsDirectory.appendingPathComponent("people.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let people = try decoder.decode([Person].self, from: data)
            print("✅ Loaded \(people.count) people from \(fileURL.path)")
            return people
        } catch {
            print("ℹ️ No existing people data found (this is normal for first launch)")
            return []
        }
    }
    
    // MARK: - Groups Data
    
    func saveGroups(_ groups: [Group]) {
        let fileURL = documentsDirectory.appendingPathComponent("groups.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(groups)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(groups.count) groups to \(fileURL.path)")
        } catch {
            print("❌ Error saving groups: \(error)")
        }
    }
    
    func loadGroups() -> [Group] {
        let fileURL = documentsDirectory.appendingPathComponent("groups.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let groups = try decoder.decode([Group].self, from: data)
            print("✅ Loaded \(groups.count) groups from \(fileURL.path)")
            return groups
        } catch {
            print("ℹ️ No existing groups data found (this is normal for first launch)")
            return []
        }
    }
    
    // MARK: - Migration from UserDefaults (one-time)
    
    func migrateFromUserDefaultsIfNeeded() {
        // Migrate people
        if let data = UserDefaults.standard.data(forKey: "SavedPeople"),
           let people = try? JSONDecoder().decode([Person].self, from: data) {
            savePeople(people)
            UserDefaults.standard.removeObject(forKey: "SavedPeople")
            print("✅ Migrated people from UserDefaults to file storage")
        }
        
        // Migrate groups
        if let data = UserDefaults.standard.data(forKey: "SavedGroups"),
           let groups = try? JSONDecoder().decode([Group].self, from: data) {
            saveGroups(groups)
            UserDefaults.standard.removeObject(forKey: "SavedGroups")
            print("✅ Migrated groups from UserDefaults to file storage")
        }
    }
}

