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
    
    // MARK: - Actions Data

    func saveActions(_ actions: [RelationshipAction]) {
        let fileURL = documentsDirectory.appendingPathComponent("actions.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(actions)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(actions.count) actions to \(fileURL.path)")
        } catch {
            print("❌ Error saving actions: \(error)")
        }
    }

    func loadActions() -> [RelationshipAction] {
        let fileURL = documentsDirectory.appendingPathComponent("actions.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let actions = try decoder.decode([RelationshipAction].self, from: data)
            print("✅ Loaded \(actions.count) actions from \(fileURL.path)")
            return actions
        } catch {
            print("ℹ️ No existing actions data found (this is normal for first launch)")
            return []
        }
    }

    // MARK: - High Agency Problems Data

    func saveHighAgencyProblems(_ problems: [HighAgencyProblem]) {
        let fileURL = documentsDirectory.appendingPathComponent("highAgencyProblems.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(problems)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(problems.count) high-agency problems to \(fileURL.path)")
        } catch {
            print("❌ Error saving high-agency problems: \(error)")
        }
    }

    func loadHighAgencyProblems() -> [HighAgencyProblem] {
        let fileURL = documentsDirectory.appendingPathComponent("highAgencyProblems.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let problems = try decoder.decode([HighAgencyProblem].self, from: data)
            print("✅ Loaded \(problems.count) high-agency problems from \(fileURL.path)")
            return problems
        } catch {
            print("ℹ️ No existing high-agency problems data found (this is normal for first launch)")
            return []
        }
    }

    // MARK: - Prayers Data

    func savePrayers(_ prayers: [Prayer]) {
        let fileURL = documentsDirectory.appendingPathComponent("prayers.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(prayers)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(prayers.count) prayers to \(fileURL.path)")
        } catch {
            print("❌ Error saving prayers: \(error)")
        }
    }

    func loadPrayers() -> [Prayer] {
        let fileURL = documentsDirectory.appendingPathComponent("prayers.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let prayers = try decoder.decode([Prayer].self, from: data)
            print("✅ Loaded \(prayers.count) prayers from \(fileURL.path)")
            return prayers
        } catch {
            print("ℹ️ No existing prayers data found (this is normal for first launch)")
            return []
        }
    }

    // MARK: - Revelations Data

    func saveRevelations(_ revelations: [Revelation]) {
        let fileURL = documentsDirectory.appendingPathComponent("revelations.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(revelations)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(revelations.count) revelations to \(fileURL.path)")
        } catch {
            print("❌ Error saving revelations: \(error)")
        }
    }

    func loadRevelations() -> [Revelation] {
        let fileURL = documentsDirectory.appendingPathComponent("revelations.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let revelations = try decoder.decode([Revelation].self, from: data)
            print("✅ Loaded \(revelations.count) revelations from \(fileURL.path)")
            return revelations
        } catch {
            print("ℹ️ No existing revelations data found (this is normal for first launch)")
            return []
        }
    }

    // MARK: - Routine Entries Data

    func saveRoutineEntries(_ entries: [RoutineEntry]) {
        let fileURL = documentsDirectory.appendingPathComponent("routineEntries.json")
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(entries)
            try data.write(to: fileURL, options: .atomic)
            print("✅ Saved \(entries.count) routine entries to \(fileURL.path)")
        } catch {
            print("❌ Error saving routine entries: \(error)")
        }
    }

    func loadRoutineEntries() -> [RoutineEntry] {
        let fileURL = documentsDirectory.appendingPathComponent("routineEntries.json")
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let entries = try decoder.decode([RoutineEntry].self, from: data)
            print("✅ Loaded \(entries.count) routine entries from \(fileURL.path)")
            return entries
        } catch {
            print("ℹ️ No existing routine entries data found (this is normal for first launch)")
            return []
        }
    }

    // MARK: - Revelation Prompts

    func saveRevelationPrompts(_ prompts: [RevelationPrompt]) {
        let fileURL = documentsDirectory.appendingPathComponent("revelationPrompts.json")
        do {
            let data = try JSONEncoder().encode(prompts)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("❌ Error saving revelation prompts: \(error)")
        }
    }

    func loadRevelationPrompts() -> [RevelationPrompt]? {
        let fileURL = documentsDirectory.appendingPathComponent("revelationPrompts.json")
        guard let data = try? Data(contentsOf: fileURL),
              let prompts = try? JSONDecoder().decode([RevelationPrompt].self, from: data) else {
            return nil
        }
        return prompts
    }

    // MARK: - Prayer Prompts

    func savePrayerPrompts(_ prompts: [PrayerPrompt]) {
        let fileURL = documentsDirectory.appendingPathComponent("prayerPrompts.json")
        do {
            let data = try JSONEncoder().encode(prompts)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("❌ Error saving prayer prompts: \(error)")
        }
    }

    func loadPrayerPrompts() -> [PrayerPrompt]? {
        let fileURL = documentsDirectory.appendingPathComponent("prayerPrompts.json")
        guard let data = try? Data(contentsOf: fileURL),
              let prompts = try? JSONDecoder().decode([PrayerPrompt].self, from: data) else {
            return nil
        }
        return prompts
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

