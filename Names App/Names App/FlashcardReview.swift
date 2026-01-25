//
//  FlashcardReview.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation
import Combine

/// Tracks review history and spaced repetition data for a person
struct FlashcardReview: Identifiable, Codable {
    let id: UUID // Person ID
    var reviewCount: Int
    var correctCount: Int
    var lastReviewed: Date?
    var nextReviewDate: Date?
    var easeFactor: Double // Spaced repetition ease factor (default 2.5)
    var interval: Int // Days until next review
    
    init(personId: UUID) {
        self.id = personId
        self.reviewCount = 0
        self.correctCount = 0
        self.lastReviewed = nil
        self.nextReviewDate = nil
        self.easeFactor = 2.5
        self.interval = 1
    }
    
    /// Calculate accuracy percentage
    var accuracy: Double {
        guard reviewCount > 0 else { return 0 }
        return Double(correctCount) / Double(reviewCount)
    }
    
    /// Check if card is due for review
    var isDue: Bool {
        guard let nextReview = nextReviewDate else { return true }
        return Date() >= nextReview
    }
    
    /// Update review after a correct answer
    mutating func markCorrect() {
        reviewCount += 1
        correctCount += 1
        lastReviewed = Date()
        
        // Spaced repetition algorithm (simplified SM-2)
        if interval == 1 {
            interval = 2
        } else {
            interval = Int(Double(interval) * easeFactor)
        }
        
        // Cap interval at 365 days
        interval = min(interval, 365)
        
        nextReviewDate = Calendar.current.date(byAdding: .day, value: interval, to: Date())
    }
    
    /// Update review after an incorrect answer
    mutating func markIncorrect() {
        reviewCount += 1
        lastReviewed = Date()
        
        // Reset interval and slightly decrease ease factor
        interval = 1
        easeFactor = max(1.3, easeFactor - 0.15)
        
        // Schedule for review tomorrow
        nextReviewDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
    }
}

/// Manages flashcard review data
class FlashcardReviewManager: ObservableObject {
    @Published var reviews: [UUID: FlashcardReview] = [:]
    
    private let persistenceKey = "flashcard_reviews"
    
    init() {
        loadReviews()
    }
    
    func getReview(for personId: UUID) -> FlashcardReview {
        if let review = reviews[personId] {
            return review
        }
        let newReview = FlashcardReview(personId: personId)
        reviews[personId] = newReview
        return newReview
    }
    
    func markCorrect(for personId: UUID) {
        var review = getReview(for: personId)
        review.markCorrect()
        reviews[personId] = review
        saveReviews()
    }
    
    func markIncorrect(for personId: UUID) {
        var review = getReview(for: personId)
        review.markIncorrect()
        reviews[personId] = review
        saveReviews()
    }
    
    func resetReview(for personId: UUID) {
        reviews[personId] = FlashcardReview(personId: personId)
        saveReviews()
    }
    
    func resetAll() {
        reviews.removeAll()
        saveReviews()
    }
    
    private func saveReviews() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(reviews) {
            UserDefaults.standard.set(data, forKey: persistenceKey)
        }
    }
    
    private func loadReviews() {
        guard let data = UserDefaults.standard.data(forKey: persistenceKey) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let loaded = try? decoder.decode([UUID: FlashcardReview].self, from: data) {
            reviews = loaded
        }
    }
}

