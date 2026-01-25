//
//  PersonCard.swift
//  Names App
//
//  Created for Voice Add Person feature
//

import Foundation

struct PersonCard: Codable {
    let name: String
    let whereMet: String?
    let whenMet: String?
    let groupName: String? // Name of the group mentioned in the transcript
    let keyFacts: [String]
    let followUps: [String]
    let notes: String
}

