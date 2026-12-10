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
    @Published var actions: [RelationshipAction] = []
    @Published var highAgencyProblems: [HighAgencyProblem] = []
    @Published var prayers: [Prayer] = []
    @Published var prayerPrompts: [PrayerPrompt] = []
    @Published var revelations: [Revelation] = []
    @Published var revelationPrompts: [RevelationPrompt] = []
    @Published var routineEntries: [RoutineEntry] = []

    init() {
        DataPersistence.shared.migrateFromUserDefaultsIfNeeded()
        loadPeople()
        loadActions()
        loadHighAgencyProblems()
        loadPrayers()
        loadPrayerPrompts()
        loadRevelations()
        loadRevelationPrompts()
        loadRoutineEntries()
    }

    // MARK: - People CRUD

    func addPerson(
        name: String,
        groupId: UUID? = nil,
        categoryIds: [UUID]? = nil,
        relationshipTier: RelationshipTier = .remember,
        whereMet: String = "",
        context: String = "",
        notes: String = ""
    ) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        let trimmedWhereMet = whereMet.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContext = context.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        let person = Person(
            name: trimmedName,
            notes: trimmedNotes,
            groupId: groupId,
            categoryIds: categoryIds,
            relationshipTier: relationshipTier,
            whyTheyMatter: trimmedContext,
            whereMet: trimmedWhereMet
        )
        people.append(person)
        savePeople()
    }

    func deletePerson(at offsets: IndexSet) {
        let peopleToDelete = offsets.map { people[$0] }
        people.remove(atOffsets: offsets)

        for person in peopleToDelete {
            if let photoFileName = person.photoFileName {
                ImageManager.shared.deleteImage(fileName: photoFileName)
            }
            // Remove associated actions
            actions.removeAll { $0.personId == person.id }
        }

        savePeople()
        saveActions()
    }

    func updatePerson(_ person: Person, name: String? = nil, notes: String? = nil, photo: UIImage? = nil, groupId: UUID?? = nil, categoryIds: [UUID]? = nil, relationshipTier: RelationshipTier? = nil, closeness: Closeness?? = nil, whyTheyMatter: String? = nil, cadenceDays: Int?? = nil, status: PersonStatus? = nil, whereMet: String? = nil, whenMet: Date? = nil, isFavorite: Bool? = nil) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }

        var updatedPerson = person

        if let newName = name {
            updatedPerson.name = newName
        }
        if let newNotes = notes {
            updatedPerson.notes = newNotes
        }
        if case .some(let newGroupId) = groupId {
            updatedPerson.groupId = newGroupId
        }
        if let newCategoryIds = categoryIds {
            updatedPerson.categoryIds = newCategoryIds
        }
        if let newTier = relationshipTier {
            updatedPerson.relationshipTier = newTier
        }
        if case .some(let newCloseness) = closeness {
            updatedPerson.closeness = newCloseness
        }
        if let newWhy = whyTheyMatter {
            updatedPerson.whyTheyMatter = newWhy
        }
        if case .some(let newCadence) = cadenceDays {
            updatedPerson.cadenceDays = newCadence
        }
        if let newStatus = status {
            updatedPerson.status = newStatus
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
            if let oldFileName = person.photoFileName {
                ImageManager.shared.deleteImage(fileName: oldFileName)
            }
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

    func updateFollowUp(for person: Person, date: Date?) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }
        people[index].followUpDate = date
        savePeople()
    }

    func updateConnectedThrough(for person: Person, connectedThroughId: UUID?) {
        guard let index = people.firstIndex(where: { $0.id == person.id }) else { return }
        people[index].connectedThroughId = connectedThroughId
        savePeople()
    }

    func movePeople(fromGroupId: UUID, toGroupId: UUID) {
        for index in people.indices {
            if people[index].groupId == fromGroupId {
                people[index].groupId = toGroupId
            }
            // Also update categoryIds
            if let catIndex = people[index].categoryIds.firstIndex(of: fromGroupId) {
                people[index].categoryIds[catIndex] = toGroupId
            }
        }
        savePeople()
    }

    // MARK: - People Queries

    func people(in groupId: UUID?) -> [Person] {
        if let groupId = groupId {
            return people.filter { $0.categoryIds.contains(groupId) || $0.groupId == groupId }
        } else {
            return people.filter { $0.categoryIds.isEmpty && $0.groupId == nil }
        }
    }

    func allPeople() -> [Person] {
        return people
    }

    func activePeople() -> [Person] {
        return people.filter { $0.status == .active }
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
            person.whereMet.lowercased().contains(lowercasedQuery) ||
            person.whyTheyMatter.lowercased().contains(lowercasedQuery)
        }
    }

    func people(forTier tier: RelationshipTier) -> [Person] {
        return people.filter { $0.relationshipTier == tier && $0.status == .active }
    }

    func peopleNotContactedRecently(days: Int = 30) -> [Person] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return people.filter { person in
            guard let lastContacted = person.lastContacted else { return true }
            return lastContacted < cutoffDate
        }
    }

    func peopleWithUpcomingFollowUps() -> [Person] {
        return people.filter { $0.followUpDate != nil }
            .sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
    }

    func overdueFollowUps() -> [Person] {
        let now = Date()
        return people.filter { person in
            guard let followUpDate = person.followUpDate else { return false }
            return followUpDate <= now
        }.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
    }

    // MARK: - Weekly Queue

    /// Priority score for surfacing who to invest in this week.
    /// Higher score = more urgent.
    func priorityScore(for person: Person) -> Double {
        guard person.status == .active else { return 0 }
        // "Remember" tier people don't appear in the invest queue
        guard person.relationshipTier != .remember else { return 0 }

        var score: Double = 0

        // Tier weight
        score += Double(person.relationshipTier.weight) * 10

        // How overdue relative to cadence
        if let cadenceDays = person.cadenceDays, cadenceDays > 0 {
            let daysSinceContact: Int
            if let last = person.lastContacted {
                daysSinceContact = Calendar.current.dateComponents([.day], from: last, to: Date()).day ?? 0
            } else {
                daysSinceContact = 999
            }
            let overdueRatio = Double(daysSinceContact) / Double(cadenceDays)
            score += min(overdueRatio * 15, 60) // Cap at 60 bonus
        } else {
            // No cadence set — use 30 days as default
            if let last = person.lastContacted {
                let daysSince = Calendar.current.dateComponents([.day], from: last, to: Date()).day ?? 0
                score += min(Double(daysSince) / 30.0 * 10, 30)
            } else {
                score += 20 // Never contacted gets a moderate boost
            }
        }

        // Open actions boost
        let openActions = actions.filter { $0.personId == person.id && $0.status != .done }
        score += Double(openActions.count) * 8

        // Overdue follow-up boost
        if let followUp = person.followUpDate, followUp <= Date() {
            score += 15
        }

        // "Why they matter" filled in = user has articulated intent
        if !person.whyTheyMatter.isEmpty {
            score += 5
        }

        return score
    }

    /// People to invest in this week, sorted by priority.
    func weeklyQueue(limit: Int = 7) -> [Person] {
        return activePeople()
            .filter { $0.relationshipTier != .remember }
            .sorted { priorityScore(for: $0) > priorityScore(for: $1) }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: - Actions CRUD

    func addAction(_ action: RelationshipAction) {
        actions.append(action)
        saveActions()
    }

    func updateAction(_ action: RelationshipAction) {
        guard let index = actions.firstIndex(where: { $0.id == action.id }) else { return }
        actions[index] = action
        saveActions()
    }

    func deleteAction(_ action: RelationshipAction) {
        actions.removeAll { $0.id == action.id }
        saveActions()
    }

    func actions(for personId: UUID) -> [RelationshipAction] {
        return actions.filter { $0.personId == personId }
    }

    func openActions(for personId: UUID) -> [RelationshipAction] {
        return actions.filter { $0.personId == personId && $0.status != .done }
    }

    func thankYouActions() -> [RelationshipAction] {
        return actions.filter { $0.actionType == .thankYou }
    }

    func openThankYouActions() -> [RelationshipAction] {
        return actions.filter { $0.actionType == .thankYou && $0.status != .done }
    }

    // MARK: - High Agency Problems CRUD

    func addHighAgencyProblem(_ problem: HighAgencyProblem) {
        highAgencyProblems.append(problem)
        saveHighAgencyProblems()
    }

    func updateHighAgencyProblem(_ problem: HighAgencyProblem) {
        guard let index = highAgencyProblems.firstIndex(where: { $0.id == problem.id }) else { return }
        var updated = problem
        updated.updatedAt = Date()
        highAgencyProblems[index] = updated
        saveHighAgencyProblems()
    }

    func deleteHighAgencyProblem(_ problem: HighAgencyProblem) {
        highAgencyProblems.removeAll { $0.id == problem.id }
        saveHighAgencyProblems()
    }

    // MARK: - Suggestions

    struct Suggestion: Identifiable {
        let id = UUID()
        let personId: UUID
        let icon: String
        let message: String
        let suggestedActionType: ActionType?
    }

    func generateSuggestions(limit: Int = 5) -> [Suggestion] {
        var suggestions: [Suggestion] = []
        let active = activePeople()

        for person in active {
            guard person.relationshipTier != .remember else { continue }

            let daysSinceContact: Int? = person.lastContacted.map {
                Calendar.current.dateComponents([.day], from: $0, to: Date()).day ?? 0
            }

            // Overdue relative to cadence
            if let cadence = person.cadenceDays, cadence > 0, let days = daysSinceContact, days > cadence {
                let overdueBy = days - cadence
                suggestions.append(Suggestion(
                    personId: person.id,
                    icon: "clock.badge.exclamationmark",
                    message: "\(person.name) — \(overdueBy) days past your \(cadence)-day check-in cadence",
                    suggestedActionType: .checkIn
                ))
            }

            // Core person with no open actions
            if person.relationshipTier == .core {
                let hasOpenAction = actions.contains { $0.personId == person.id && $0.status != .done }
                if !hasOpenAction {
                    suggestions.append(Suggestion(
                        personId: person.id,
                        icon: "heart",
                        message: "\(person.name) is core but has no open actions — maybe check in or plan something?",
                        suggestedActionType: .checkIn
                    ))
                }
            }

            // Never contacted
            if person.lastContacted == nil && person.relationshipTier != .remember {
                suggestions.append(Suggestion(
                    personId: person.id,
                    icon: "hand.wave",
                    message: "You haven't reached out to \(person.name) yet — start the relationship",
                    suggestedActionType: .followUp
                ))
            }

            // Long time no contact (60+ days, non-remember)
            if let days = daysSinceContact, days >= 60, person.cadenceDays == nil {
                suggestions.append(Suggestion(
                    personId: person.id,
                    icon: "person.wave.2",
                    message: "\(person.name) — it's been \(days) days since you last connected",
                    suggestedActionType: .checkIn
                ))
            }

            // Has "why they matter" but no actions — gentle nudge
            if !person.whyTheyMatter.isEmpty {
                let hasOpenAction = actions.contains { $0.personId == person.id && $0.status != .done }
                if !hasOpenAction, let days = daysSinceContact, days > 30 {
                    suggestions.append(Suggestion(
                        personId: person.id,
                        icon: "lightbulb",
                        message: "You said \"\(person.whyTheyMatter)\" — a thank-you or check-in might be meaningful",
                        suggestedActionType: .thankYou
                    ))
                }
            }
        }

        // Sort: core people first, then by how compelling the suggestion is
        suggestions.sort { a, b in
            let personA = people.first { $0.id == a.personId }
            let personB = people.first { $0.id == b.personId }
            let tierA = personA?.relationshipTier.weight ?? 0
            let tierB = personB?.relationshipTier.weight ?? 0
            return tierA > tierB
        }

        // Deduplicate by person (one suggestion per person)
        var seenPersonIds = Set<UUID>()
        var unique: [Suggestion] = []
        for s in suggestions {
            if !seenPersonIds.contains(s.personId) {
                unique.append(s)
                seenPersonIds.insert(s.personId)
            }
        }

        return Array(unique.prefix(limit))
    }

    // MARK: - Prayers CRUD

    func addPrayer(_ prayer: Prayer) {
        prayers.append(prayer)
        savePrayers()
    }

    func updatePrayer(_ prayer: Prayer) {
        guard let index = prayers.firstIndex(where: { $0.id == prayer.id }) else { return }
        prayers[index] = prayer
        savePrayers()
    }

    func deletePrayer(_ prayer: Prayer) {
        prayers.removeAll { $0.id == prayer.id }
        savePrayers()
    }

    func addNoteToPrayer(_ prayer: Prayer, text: String) {
        guard let index = prayers.firstIndex(where: { $0.id == prayer.id }) else { return }
        let note = PrayerNote(text: text)
        prayers[index].notes.append(note)
        savePrayers()
    }

    func deleteNoteFromPrayer(_ prayer: Prayer, noteId: UUID) {
        guard let index = prayers.firstIndex(where: { $0.id == prayer.id }) else { return }
        prayers[index].notes.removeAll { $0.id == noteId }
        savePrayers()
    }

    func addNoteToItemInPrayer(_ prayer: Prayer, sectionId: UUID, itemId: UUID, text: String) {
        guard let pIdx = prayers.firstIndex(where: { $0.id == prayer.id }),
              let sIdx = prayers[pIdx].sections.firstIndex(where: { $0.id == sectionId }),
              let iIdx = prayers[pIdx].sections[sIdx].items.firstIndex(where: { $0.id == itemId }) else { return }
        prayers[pIdx].sections[sIdx].items[iIdx].notes.append(JournalItemNote(text: text))
        savePrayers()
    }

    func deleteNoteFromItemInPrayer(_ prayer: Prayer, sectionId: UUID, itemId: UUID, noteId: UUID) {
        guard let pIdx = prayers.firstIndex(where: { $0.id == prayer.id }),
              let sIdx = prayers[pIdx].sections.firstIndex(where: { $0.id == sectionId }),
              let iIdx = prayers[pIdx].sections[sIdx].items.firstIndex(where: { $0.id == itemId }) else { return }
        prayers[pIdx].sections[sIdx].items[iIdx].notes.removeAll { $0.id == noteId }
        savePrayers()
    }

    func markPrayerAnswered(_ prayer: Prayer, note: String = "") {
        guard let index = prayers.firstIndex(where: { $0.id == prayer.id }) else { return }
        prayers[index].isAnswered = true
        prayers[index].answeredDate = Date()
        prayers[index].answeredNote = note
        savePrayers()
    }

    func reopenPrayer(_ prayer: Prayer) {
        guard let index = prayers.firstIndex(where: { $0.id == prayer.id }) else { return }
        prayers[index].isAnswered = false
        prayers[index].answeredDate = nil
        prayers[index].answeredNote = ""
        savePrayers()
    }

    func prayers(for personId: UUID) -> [Prayer] {
        return prayers.filter { $0.personIds.contains(personId) }
    }

    func activePrayers() -> [Prayer] {
        return prayers.filter { !$0.isAnswered }
    }

    func answeredPrayers() -> [Prayer] {
        return prayers.filter { $0.isAnswered }
    }

    // MARK: - Persistence

    func savePeople() {
        DataPersistence.shared.savePeople(people)
    }

    private func loadPeople() {
        people = DataPersistence.shared.loadPeople()
    }

    private func saveActions() {
        DataPersistence.shared.saveActions(actions)
    }

    private func loadActions() {
        actions = DataPersistence.shared.loadActions()
    }

    private func saveHighAgencyProblems() {
        DataPersistence.shared.saveHighAgencyProblems(highAgencyProblems)
    }

    private func loadHighAgencyProblems() {
        highAgencyProblems = DataPersistence.shared.loadHighAgencyProblems()
    }

    private func savePrayers() {
        DataPersistence.shared.savePrayers(prayers)
    }

    private func loadPrayers() {
        prayers = DataPersistence.shared.loadPrayers()
    }

    // MARK: - Prayer Prompts

    func addPrayerPrompt(_ prompt: PrayerPrompt) {
        prayerPrompts.append(prompt)
        savePrayerPrompts()
    }

    func updatePrayerPrompt(_ prompt: PrayerPrompt) {
        guard let index = prayerPrompts.firstIndex(where: { $0.id == prompt.id }) else { return }
        prayerPrompts[index] = prompt
        savePrayerPrompts()
    }

    func deletePrayerPrompt(_ prompt: PrayerPrompt) {
        prayerPrompts.removeAll { $0.id == prompt.id }
        savePrayerPrompts()
    }

    func movePrayerPrompt(from source: IndexSet, to destination: Int) {
        prayerPrompts.move(fromOffsets: source, toOffset: destination)
        for i in prayerPrompts.indices {
            prayerPrompts[i].sortOrder = i
        }
        savePrayerPrompts()
    }

    private func savePrayerPrompts() {
        DataPersistence.shared.savePrayerPrompts(prayerPrompts)
    }

    private func loadPrayerPrompts() {
        if let saved = DataPersistence.shared.loadPrayerPrompts() {
            var mergedPrompts = saved.sorted { $0.sortOrder < $1.sortOrder }
            var didUpdateSavedPrompts = false

            if let index = mergedPrompts.firstIndex(where: { $0.title == "Where were you out of alignment yesterday?" }) {
                mergedPrompts[index].title = "Daily Repentance"
                didUpdateSavedPrompts = true
            }

            var existingTitles = Set(mergedPrompts.map { $0.title })
            var nextSortOrder = (mergedPrompts.map { $0.sortOrder }.max() ?? -1) + 1

            for defaultPrompt in PrayerPrompt.defaults where !existingTitles.contains(defaultPrompt.title) {
                var prompt = defaultPrompt
                prompt.sortOrder = nextSortOrder
                mergedPrompts.append(prompt)
                existingTitles.insert(prompt.title)
                nextSortOrder += 1
            }

            prayerPrompts = mergedPrompts.sorted { $0.sortOrder < $1.sortOrder }
            if didUpdateSavedPrompts || prayerPrompts.count != saved.count {
                savePrayerPrompts()
            }
        } else {
            prayerPrompts = PrayerPrompt.defaults
            savePrayerPrompts()
        }
    }

    // MARK: - Revelations CRUD

    func addRevelation(_ revelation: Revelation) {
        revelations.append(revelation)
        saveRevelations()
    }

    func updateRevelation(_ revelation: Revelation) {
        guard let index = revelations.firstIndex(where: { $0.id == revelation.id }) else { return }
        revelations[index] = revelation
        saveRevelations()
    }

    func deleteRevelation(_ revelation: Revelation) {
        revelations.removeAll { $0.id == revelation.id }
        saveRevelations()
    }

    func addNoteToRevelation(_ revelation: Revelation, text: String) {
        guard let index = revelations.firstIndex(where: { $0.id == revelation.id }) else { return }
        let note = RevelationNote(text: text)
        revelations[index].notes.append(note)
        saveRevelations()
    }

    func deleteNoteFromRevelation(_ revelation: Revelation, noteId: UUID) {
        guard let index = revelations.firstIndex(where: { $0.id == revelation.id }) else { return }
        revelations[index].notes.removeAll { $0.id == noteId }
        saveRevelations()
    }

    func addNoteToItemInRevelation(_ revelation: Revelation, sectionId: UUID, itemId: UUID, text: String) {
        guard let rIdx = revelations.firstIndex(where: { $0.id == revelation.id }),
              let sIdx = revelations[rIdx].sections.firstIndex(where: { $0.id == sectionId }),
              let iIdx = revelations[rIdx].sections[sIdx].items.firstIndex(where: { $0.id == itemId }) else { return }
        revelations[rIdx].sections[sIdx].items[iIdx].notes.append(JournalItemNote(text: text))
        saveRevelations()
    }

    func deleteNoteFromItemInRevelation(_ revelation: Revelation, sectionId: UUID, itemId: UUID, noteId: UUID) {
        guard let rIdx = revelations.firstIndex(where: { $0.id == revelation.id }),
              let sIdx = revelations[rIdx].sections.firstIndex(where: { $0.id == sectionId }),
              let iIdx = revelations[rIdx].sections[sIdx].items.firstIndex(where: { $0.id == itemId }) else { return }
        revelations[rIdx].sections[sIdx].items[iIdx].notes.removeAll { $0.id == noteId }
        saveRevelations()
    }

    func markAnswerReceived(_ revelation: Revelation, note: String = "") {
        guard let index = revelations.firstIndex(where: { $0.id == revelation.id }) else { return }
        revelations[index].answerReceived = true
        revelations[index].answerDate = Date()
        revelations[index].answerNote = note
        saveRevelations()
    }

    func reopenRevelation(_ revelation: Revelation) {
        guard let index = revelations.firstIndex(where: { $0.id == revelation.id }) else { return }
        revelations[index].answerReceived = false
        revelations[index].answerDate = nil
        revelations[index].answerNote = ""
        saveRevelations()
    }

    func activeRevelations() -> [Revelation] {
        return revelations.filter { !$0.answerReceived }
    }

    func answeredRevelations() -> [Revelation] {
        return revelations.filter { $0.answerReceived }
    }

    // MARK: - Revelation Prompts

    func addRevelationPrompt(_ prompt: RevelationPrompt) {
        revelationPrompts.append(prompt)
        saveRevelationPrompts()
    }

    func updateRevelationPrompt(_ prompt: RevelationPrompt) {
        guard let index = revelationPrompts.firstIndex(where: { $0.id == prompt.id }) else { return }
        revelationPrompts[index] = prompt
        saveRevelationPrompts()
    }

    func deleteRevelationPrompt(_ prompt: RevelationPrompt) {
        revelationPrompts.removeAll { $0.id == prompt.id }
        saveRevelationPrompts()
    }

    func moveRevelationPrompt(from source: IndexSet, to destination: Int) {
        revelationPrompts.move(fromOffsets: source, toOffset: destination)
        for i in revelationPrompts.indices {
            revelationPrompts[i].sortOrder = i
        }
        saveRevelationPrompts()
    }

    private func saveRevelations() {
        DataPersistence.shared.saveRevelations(revelations)
    }

    private func loadRevelations() {
        revelations = DataPersistence.shared.loadRevelations()
    }

    // MARK: - Routine Entries CRUD

    func addRoutineEntry(_ entry: RoutineEntry) {
        routineEntries.append(entry)
        saveRoutineEntries()
    }

    func updateRoutineEntry(_ entry: RoutineEntry) {
        guard let index = routineEntries.firstIndex(where: { $0.id == entry.id }) else { return }
        routineEntries[index] = entry
        routineEntries[index].updatedAt = Date()
        saveRoutineEntries()
    }

    func deleteRoutineEntry(_ entry: RoutineEntry) {
        routineEntries.removeAll { $0.id == entry.id }
        saveRoutineEntries()
    }

    private func saveRoutineEntries() {
        DataPersistence.shared.saveRoutineEntries(routineEntries)
    }

    private func loadRoutineEntries() {
        routineEntries = DataPersistence.shared.loadRoutineEntries()
    }

    private func saveRevelationPrompts() {
        DataPersistence.shared.saveRevelationPrompts(revelationPrompts)
    }

    private func loadRevelationPrompts() {
        if let saved = DataPersistence.shared.loadRevelationPrompts() {
            revelationPrompts = saved.sorted { $0.sortOrder < $1.sortOrder }
        } else {
            revelationPrompts = RevelationPrompt.defaults
            saveRevelationPrompts()
        }
    }
}
