//
//  RoutineEntry.swift
//  Names App
//
//  Daily routine entries that can appear alongside prayers and revelation.
//

import Foundation

enum RoutineEntryKind: String, Codable, CaseIterable, Identifiable {
    case morningAlignment
    case process
    case eveningReflection

    static let allCases: [RoutineEntryKind] = [.morningAlignment, .eveningReflection]

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morningAlignment:
            return "Morning Alignment"
        case .process:
            return "Process"
        case .eveningReflection:
            return "Evening Reflection"
        }
    }

    var icon: String {
        switch self {
        case .morningAlignment:
            return "sunrise.fill"
        case .process:
            return "checkmark.circle.fill"
        case .eveningReflection:
            return "moon.stars.fill"
        }
    }

    var accentName: String {
        switch self {
        case .morningAlignment:
            return "terracotta"
        case .process:
            return "sage"
        case .eveningReflection:
            return "dustyBlue"
        }
    }

    var prompts: [String] {
        switch self {
        case .morningAlignment:
            return [
                "Where will you expect abundance today?",
                "What are you releasing control over today?",
                "What areas do you want to visualize success in today?",
                "How will you stay present where your feet are?",
                "What controllable actions will you take today?",
                "If happiness and joy were a process, what actions would you take today?",
                "What would excellence look like today if the outcome was not the point?"
            ]
        case .process:
            return [
                "In what ways did you focus on the process today?"
            ]
        case .eveningReflection:
            return [
                "Three things you did well",
                "One thing you can improve on tomorrow"
            ]
        }
    }
}

struct RoutineResponse: Identifiable, Codable, Equatable {
    let id: UUID
    var prompt: String
    var text: String

    init(prompt: String, text: String) {
        self.id = UUID()
        self.prompt = prompt
        self.text = text
    }
}

struct RoutineEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var kind: RoutineEntryKind
    var responses: [RoutineResponse]
    var dateCreated: Date
    var updatedAt: Date

    init(kind: RoutineEntryKind, responses: [RoutineResponse] = []) {
        self.id = UUID()
        self.kind = kind
        self.responses = responses
        self.dateCreated = Date()
        self.updatedAt = Date()
    }

    var hasContent: Bool {
        responses.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
