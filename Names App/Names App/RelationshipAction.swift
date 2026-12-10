//
//  RelationshipAction.swift
//  Names App
//
//  Actions attached to people — thank-you notes, follow-ups,
//  invites, check-ins, and more.
//

import Foundation

// MARK: - Action Type

enum ActionType: String, Codable, CaseIterable {
    case thankYou
    case prayFor
    case followUp
    case invite
    case checkIn
    case birthday
    case congratulate
    case custom

    var label: String {
        switch self {
        case .thankYou: return "Thank You"
        case .prayFor: return "Pray For"
        case .followUp: return "Follow Up"
        case .invite: return "Invite"
        case .checkIn: return "Check In"
        case .birthday: return "Birthday"
        case .congratulate: return "Congratulate"
        case .custom: return "Other"
        }
    }

    var icon: String {
        switch self {
        case .thankYou: return "heart.text.square"
        case .prayFor: return "hands.sparkles"
        case .followUp: return "arrow.uturn.forward"
        case .invite: return "envelope.open"
        case .checkIn: return "hand.wave"
        case .birthday: return "gift"
        case .congratulate: return "hands.clap"
        case .custom: return "star"
        }
    }
}

// MARK: - Action Status

enum ActionStatus: String, Codable, CaseIterable {
    case idea
    case readyToWrite
    case done

    var label: String {
        switch self {
        case .idea: return "Idea"
        case .readyToWrite: return "Ready"
        case .done: return "Done"
        }
    }
}

// MARK: - Relationship Action

struct RelationshipAction: Identifiable, Codable {
    let id: UUID
    var personId: UUID
    var actionType: ActionType
    var title: String
    var reason: String
    var dateAdded: Date
    var targetDate: Date?
    var status: ActionStatus
    var contextNotes: String

    init(
        personId: UUID,
        actionType: ActionType,
        title: String = "",
        reason: String = "",
        targetDate: Date? = nil,
        status: ActionStatus = .idea,
        contextNotes: String = ""
    ) {
        self.id = UUID()
        self.personId = personId
        self.actionType = actionType
        self.title = title.isEmpty ? actionType.label : title
        self.reason = reason
        self.dateAdded = Date()
        self.targetDate = targetDate
        self.status = status
        self.contextNotes = contextNotes
    }
}

// MARK: - High Agency Problem

enum HighAgencyProblemStatus: String, Codable, CaseIterable {
    case active
    case resolved

    var label: String {
        switch self {
        case .active: return "Active"
        case .resolved: return "Resolved"
        }
    }
}

struct HighAgencyProblem: Identifiable, Codable {
    let id: UUID
    var title: String
    var defiesPhysics: Bool?
    var simpleDefinition: String
    var makeItWorseList: String
    var highAgencyResponse: String
    var firstStep: String
    var notes: String
    var status: HighAgencyProblemStatus
    var dateAdded: Date
    var updatedAt: Date

    init(
        title: String,
        defiesPhysics: Bool? = nil,
        simpleDefinition: String = "",
        makeItWorseList: String = "",
        highAgencyResponse: String = "",
        firstStep: String = "",
        notes: String = "",
        status: HighAgencyProblemStatus = .active
    ) {
        self.id = UUID()
        self.title = title
        self.defiesPhysics = defiesPhysics
        self.simpleDefinition = simpleDefinition
        self.makeItWorseList = makeItWorseList
        self.highAgencyResponse = highAgencyResponse
        self.firstStep = firstStep
        self.notes = notes
        self.status = status
        self.dateAdded = Date()
        self.updatedAt = Date()
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case defiesPhysics
        case simpleDefinition
        case makeItWorseList
        case highAgencyResponse
        case firstStep
        case notes
        case status
        case dateAdded
        case updatedAt
        case context
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        self.defiesPhysics = try container.decodeIfPresent(Bool.self, forKey: .defiesPhysics)
        self.simpleDefinition = try container.decodeIfPresent(String.self, forKey: .simpleDefinition)
            ?? container.decodeIfPresent(String.self, forKey: .context)
            ?? ""
        self.makeItWorseList = try container.decodeIfPresent(String.self, forKey: .makeItWorseList) ?? ""
        self.highAgencyResponse = try container.decodeIfPresent(String.self, forKey: .highAgencyResponse) ?? ""
        self.firstStep = try container.decodeIfPresent(String.self, forKey: .firstStep) ?? ""
        self.notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        self.status = try container.decodeIfPresent(HighAgencyProblemStatus.self, forKey: .status) ?? .active
        self.dateAdded = try container.decodeIfPresent(Date.self, forKey: .dateAdded) ?? Date()
        self.updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? self.dateAdded
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(defiesPhysics, forKey: .defiesPhysics)
        try container.encode(simpleDefinition, forKey: .simpleDefinition)
        try container.encode(makeItWorseList, forKey: .makeItWorseList)
        try container.encode(highAgencyResponse, forKey: .highAgencyResponse)
        try container.encode(firstStep, forKey: .firstStep)
        try container.encode(notes, forKey: .notes)
        try container.encode(status, forKey: .status)
        try container.encode(dateAdded, forKey: .dateAdded)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}
