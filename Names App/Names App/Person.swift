//
//  Person.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation

// MARK: - Relationship Tier

enum RelationshipTier: String, Codable, CaseIterable {
    case core
    case intentional
    case keepInTouch
    case remember

    var label: String {
        switch self {
        case .core: return "Core"
        case .intentional: return "Intentional"
        case .keepInTouch: return "Keep in Touch"
        case .remember: return "Remember"
        }
    }

    var icon: String {
        switch self {
        case .core: return "heart.fill"
        case .intentional: return "person.fill"
        case .keepInTouch: return "hand.wave.fill"
        case .remember: return "brain.head.profile"
        }
    }

    /// Priority weight for queue sorting (higher = surfaces faster)
    var weight: Int {
        switch self {
        case .core: return 4
        case .intentional: return 3
        case .keepInTouch: return 2
        case .remember: return 1
        }
    }
}

// MARK: - Closeness (how close the relationship actually is)

enum Closeness: String, Codable, CaseIterable {
    case inner
    case middle
    case outer

    var label: String {
        switch self {
        case .inner: return "Inner Circle"
        case .middle: return "Middle Circle"
        case .outer: return "Outer Circle"
        }
    }

    var icon: String {
        switch self {
        case .inner: return "circle.fill"
        case .middle: return "circle.inset.filled"
        case .outer: return "circle"
        }
    }

    /// Ring index (0 = closest to center)
    var ring: Int {
        switch self {
        case .inner: return 0
        case .middle: return 1
        case .outer: return 2
        }
    }
}

// MARK: - Person Status

enum PersonStatus: String, Codable, CaseIterable {
    case active
    case paused
    case archived

    var label: String {
        switch self {
        case .active: return "Active"
        case .paused: return "Paused"
        case .archived: return "Archived"
        }
    }
}

// MARK: - Person

struct Person: Identifiable, Codable {
    let id: UUID
    var name: String
    let dateAdded: Date
    var photoFileName: String?
    var notes: String

    // Legacy single-group assignment (kept for backward compat decoding)
    var groupId: UUID?

    // New: multiple categories (group IDs)
    var categoryIds: [UUID]

    // Relationship
    var relationshipTier: RelationshipTier
    var closeness: Closeness?
    var whyTheyMatter: String
    var cadenceDays: Int?
    var status: PersonStatus

    // Existing fields
    var isFavorite: Bool
    var whereMet: String
    var whenMet: Date?
    var lastContacted: Date?
    var connectedThroughId: UUID?
    var followUpDate: Date?

    init(
        name: String,
        photoFileName: String? = nil,
        notes: String = "",
        groupId: UUID? = nil,
        categoryIds: [UUID]? = nil,
        relationshipTier: RelationshipTier = .remember,
        closeness: Closeness? = nil,
        whyTheyMatter: String = "",
        cadenceDays: Int? = nil,
        status: PersonStatus = .active,
        isFavorite: Bool = false,
        whereMet: String = "",
        whenMet: Date? = nil,
        lastContacted: Date? = nil,
        connectedThroughId: UUID? = nil,
        followUpDate: Date? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.dateAdded = Date()
        self.photoFileName = photoFileName
        self.notes = notes
        self.groupId = groupId
        // If categoryIds provided use them, otherwise seed from groupId
        if let cats = categoryIds {
            self.categoryIds = cats
        } else if let gid = groupId {
            self.categoryIds = [gid]
        } else {
            self.categoryIds = []
        }
        self.relationshipTier = relationshipTier
        self.closeness = closeness
        self.whyTheyMatter = whyTheyMatter
        self.cadenceDays = cadenceDays
        self.status = status
        self.isFavorite = isFavorite
        self.whereMet = whereMet
        self.whenMet = whenMet
        self.lastContacted = lastContacted
        self.connectedThroughId = connectedThroughId
        self.followUpDate = followUpDate
    }

    // MARK: - Backward-compatible decoding

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        dateAdded = try container.decode(Date.self, forKey: .dateAdded)
        photoFileName = try container.decodeIfPresent(String.self, forKey: .photoFileName)
        notes = try container.decode(String.self, forKey: .notes)
        groupId = try container.decodeIfPresent(UUID.self, forKey: .groupId)
        isFavorite = try container.decode(Bool.self, forKey: .isFavorite)
        whereMet = try container.decode(String.self, forKey: .whereMet)
        whenMet = try container.decodeIfPresent(Date.self, forKey: .whenMet)
        lastContacted = try container.decodeIfPresent(Date.self, forKey: .lastContacted)
        connectedThroughId = try container.decodeIfPresent(UUID.self, forKey: .connectedThroughId)
        followUpDate = try container.decodeIfPresent(Date.self, forKey: .followUpDate)

        // New fields with defaults for old data
        if let decoded = try container.decodeIfPresent([UUID].self, forKey: .categoryIds) {
            categoryIds = decoded
        } else if let gid = groupId {
            categoryIds = [gid]
        } else {
            categoryIds = []
        }
        relationshipTier = try container.decodeIfPresent(RelationshipTier.self, forKey: .relationshipTier) ?? .remember
        closeness = try container.decodeIfPresent(Closeness.self, forKey: .closeness)
        whyTheyMatter = try container.decodeIfPresent(String.self, forKey: .whyTheyMatter) ?? ""
        cadenceDays = try container.decodeIfPresent(Int.self, forKey: .cadenceDays)
        status = try container.decodeIfPresent(PersonStatus.self, forKey: .status) ?? .active
    }
}
