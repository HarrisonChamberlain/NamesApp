//
//  OpenAIClient.swift
//  Names App
//
//  Created for Voice Add Person feature
//

import Foundation
import UIKit

class OpenAIClient {
    private let apiKey: String
    
    init(apiKey: String) {
        self.apiKey = apiKey
    }
    
    /// Transcribes audio file to text using OpenAI's Audio Transcription API
    /// - Parameter fileURL: URL to the audio file
    /// - Returns: Transcribed text as a String
    func transcribeAudio(fileURL: URL) async throws -> String {
        guard apiKey != "" && !apiKey.hasPrefix("YOUR_") else {
            throw TranscriptionError.apiKeyNotSet
        }
        
        let url = URL(string: "https://api.openai.com/v1/audio/transcriptions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        // Create multipart/form-data request
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // Add file data
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"audio.m4a\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/m4a\r\n\r\n".data(using: .utf8)!)
        
        let audioData = try Data(contentsOf: fileURL)
        body.append(audioData)
        body.append("\r\n".data(using: .utf8)!)
        
        // Add model parameter
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"model\"\r\n\r\n".data(using: .utf8)!)
        body.append("whisper-1\r\n".data(using: .utf8)!)
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        // Make the request
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw TranscriptionError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorData = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data) {
                throw TranscriptionError.apiError(errorData.error.message)
            }
            throw TranscriptionError.httpError(httpResponse.statusCode)
        }
        
        // Parse response
        let transcriptionResponse = try JSONDecoder().decode(TranscriptionResponse.self, from: data)
        return transcriptionResponse.text
    }
    
    // MARK: - Error Types
    
    enum TranscriptionError: LocalizedError {
        case apiKeyNotSet
        case invalidResponse
        case httpError(Int)
        case apiError(String)
        
        var errorDescription: String? {
            switch self {
            case .apiKeyNotSet:
                return "OpenAI API key is not set. Please add your API key in the app settings."
            case .invalidResponse:
                return "Invalid response from OpenAI API."
            case .httpError(let code):
                return "OpenAI API returned error code: \(code)"
            case .apiError(let message):
                return message
            }
        }
    }
    
    // MARK: - Response Models
    
    private struct TranscriptionResponse: Codable {
        let text: String
    }
    
    private struct OpenAIErrorResponse: Codable {
        let error: OpenAIError
        
        struct OpenAIError: Codable {
            let message: String
        }
    }
    
    /// Extracts structured PersonCard data from a transcript using OpenAI
    /// - Parameter transcript: The transcribed text
    /// - Returns: An array of PersonCard objects with extracted information (supports multiple people like couples and families)
    func extractPersonCard(transcript: String) async throws -> [PersonCard] {
        guard apiKey != "" && !apiKey.hasPrefix("YOUR_") else {
            throw ExtractionError.apiKeyNotSet
        }
        
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let systemPrompt = """
        You are a helpful assistant that extracts structured information about people from voice transcripts.
        
        IMPORTANT: The transcript may contain information about MULTIPLE people, such as:
        - Couples (e.g., "John and Sarah", "Mike and his wife Lisa")
        - Families with children (e.g., "Tom and Mary have two kids: Emma and Jake")
        - Multiple individuals mentioned together
        
        CRITICAL: Pay attention to voice instructions in the transcript that tell you how to structure the cards:
        - If the user says "create a separate card for [name]" or "separate card for [name]", create separate cards for those specific people
        - If the user says "separate card for each", "separate cards for all", "separate card for each individual", or "I want a separate card for each", create separate cards for ALL individuals mentioned
        - If the user says "just want it on one card", "keep it on one card", "one card", or no instruction is given, create ONE combined card
        
        For each card, extract the following information:
        - name: The person's name(s) (required, string). For a combined card, use format like "John & Sarah" or "John, Sarah & Emma". For separate cards, use individual names.
        - whereMet: Where they met or the location/context (optional, string or null)
        - whenMet: When they met or the date/time mentioned (optional, string or null)
        - groupName: The group, organization, or category mentioned (e.g., "Methodist church", "work", "church", "family", "social"). This should be a single concise group name that might match common groups. (optional, string or null)
        - keyFacts: Array of important facts (array of strings, can be empty)
        - followUps: Array of follow-up actions or things to remember to do (array of strings, can be empty)
        - notes: General notes (string). For combined cards, include all relevant context. For names mentioned but not getting their own card (like children's names), include them in the notes section.
        
        Return ONLY valid JSON matching this exact structure:
        {
            "people": [
                {
                    "name": "...",
                    "whereMet": "..." or null,
                    "whenMet": "..." or null,
                    "groupName": "..." or null,
                    "keyFacts": ["...", "..."],
                    "followUps": ["...", "..."],
                    "notes": "..."
                }
            ]
        }
        
        RULES:
        1. DEFAULT BEHAVIOR (if no instruction given): Create ONE card with all primary names combined (e.g., "Savannah & George"). Put names of children or other mentioned individuals in the notes field (e.g., "Kids' names: Jake, John, and Jack").
        2. If instruction says "separate card for each" or similar: Create a separate entry for EACH individual person mentioned (including children if their names are given).
        3. If instruction says "create a separate card for [specific name]": Create separate cards for the specified person(s) and keep others in one combined card or in notes as appropriate.
        4. If instruction says "one card" or similar: Create ONE combined card (this is the default).
        5. For combined cards: Combine names using " & " for two people or ", " and " & " for three or more (e.g., "John, Sarah & Emma").
        6. If details are mentioned about a specific person, associate them with that person's card.
        7. If details apply to multiple people, include them in the combined card's notes or in each separate card as appropriate.
        8. If the name cannot be determined, use "Unknown" as the name.
        9. Extract as much information as possible from the transcript.
        10. For groupName, extract any mention of groups, organizations, churches, workplaces, or social contexts.
        """
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": "Extract information from this transcript: \(transcript)"]
            ],
            "response_format": ["type": "json_object"] as [String: Any],
            "temperature": 0.3
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        // Make the request
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ExtractionError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorData = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data) {
                throw ExtractionError.apiError(errorData.error.message)
            }
            throw ExtractionError.httpError(httpResponse.statusCode)
        }
        
        // Parse response
        let chatResponse = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        
        guard let content = chatResponse.choices.first?.message.content else {
            throw ExtractionError.invalidResponse
        }
        
        // Parse the JSON content into array of PersonCard
        guard let jsonData = content.data(using: .utf8) else {
            throw ExtractionError.invalidJSON
        }
        
        // Try to decode as the new format with "people" array
        struct PeopleResponse: Codable {
            let people: [PersonCard]
        }
        
        do {
            let response = try JSONDecoder().decode(PeopleResponse.self, from: jsonData)
            let personCards = response.people
            
            // Validate that all names are not empty
            let validCards = personCards.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            
            if validCards.isEmpty {
                throw ExtractionError.invalidJSON
            }
            
            return validCards
        } catch {
            // Fallback: try to decode as a single PersonCard (backward compatibility)
            if let singleCard = try? JSONDecoder().decode(PersonCard.self, from: jsonData),
               !singleCard.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return [singleCard]
            }
            
            // If that fails, try to decode as a direct array
            if let directArray = try? JSONDecoder().decode([PersonCard].self, from: jsonData),
               !directArray.isEmpty {
                let validCards = directArray.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                if !validCards.isEmpty {
                    return validCards
                }
            }
            
            throw ExtractionError.invalidJSON
        }
    }
    
    // MARK: - Extraction Error Types
    
    enum ExtractionError: LocalizedError {
        case apiKeyNotSet
        case invalidResponse
        case httpError(Int)
        case apiError(String)
        case invalidJSON
        
        var errorDescription: String? {
            switch self {
            case .apiKeyNotSet:
                return "OpenAI API key is not set. Please add your API key in the app settings."
            case .invalidResponse:
                return "Invalid response from OpenAI API."
            case .httpError(let code):
                return "OpenAI API returned error code: \(code)"
            case .apiError(let message):
                return message
            case .invalidJSON:
                return "Failed to parse extracted data. Please try again."
            }
        }
    }
    
    /// Extracts person information from an image using OpenAI's Vision API
    /// - Parameter image: The UIImage to analyze
    /// - Returns: A PersonCard with extracted information including name, notes, and other details
    func extractPersonFromImage(_ image: UIImage) async throws -> PersonCard {
        guard apiKey != "" && !apiKey.hasPrefix("YOUR_") else {
            throw VisionError.apiKeyNotSet
        }
        
        // Convert image to base64
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw VisionError.imageConversionFailed
        }
        let base64Image = imageData.base64EncodedString()
        
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let systemPrompt = """
        You are a helpful assistant that extracts structured information about people from images.
        The image may contain:
        - Name cards, business cards, or contact information
        - Social media profiles (Facebook, Instagram, LinkedIn, etc.)
        - Contact lists or directories
        - Any other document or screen with person information
        
        Extract the following information and return it as valid JSON:
        - name: The person's full name (required, string). If multiple names are visible, extract the most prominent one (usually the largest text or the one near a profile picture).
        - whereMet: Where they met or the location/context mentioned (optional, string or null)
        - whenMet: When they met or the date/time mentioned (optional, string or null)
        - groupName: The group, organization, or category mentioned (e.g., "Methodist church", "work", "church", "family", "social"). This should be a single concise group name. (optional, string or null)
        - keyFacts: Array of important facts about the person visible in the image (array of strings, can be empty)
        - followUps: Array of follow-up actions or things to remember to do (array of strings, can be empty)
        - notes: All visible text content from the image, formatted as a readable summary. Include any contact info, bio text, or other details visible.
        
        Return ONLY valid JSON matching this exact structure:
        {
            "name": "...",
            "whereMet": "..." or null,
            "whenMet": "..." or null,
            "groupName": "..." or null,
            "keyFacts": ["...", "..."],
            "followUps": ["...", "..."],
            "notes": "..."
        }
        
        If the name cannot be determined, use "Unknown" as the name. Extract as much information as possible from the image.
        Focus on extracting the person's name accurately - it's usually the largest text or positioned near a profile picture.
        """
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o", // Use gpt-4o for vision capabilities
            "messages": [
                [
                    "role": "system",
                    "content": systemPrompt
                ],
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": "Extract person information from this image. Focus on finding the person's name and any other relevant details."
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)"
                            ]
                        ]
                    ]
                ]
            ],
            "response_format": ["type": "json_object"] as [String: Any],
            "temperature": 0.1, // Lower temperature for more consistent extraction
            "max_tokens": 1000
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        // Make the request
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VisionError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorData = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data) {
                throw VisionError.apiError(errorData.error.message)
            }
            throw VisionError.httpError(httpResponse.statusCode)
        }
        
        // Parse response
        let chatResponse = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        
        guard let content = chatResponse.choices.first?.message.content else {
            throw VisionError.invalidResponse
        }
        
        // Parse the JSON content into PersonCard
        guard let jsonData = content.data(using: .utf8) else {
            throw VisionError.invalidJSON
        }
        
        let personCard = try JSONDecoder().decode(PersonCard.self, from: jsonData)
        
        // Ensure name is not empty
        if personCard.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw VisionError.invalidJSON
        }
        
        return personCard
    }
    
    /// Extracts just the name from an image (lighter/faster for auto-detection)
    /// - Parameter image: The UIImage to analyze
    /// - Returns: The detected name as a String, or nil if not found
    func extractNameFromImage(_ image: UIImage) async throws -> String? {
        guard apiKey != "" && !apiKey.hasPrefix("YOUR_") else {
            throw VisionError.apiKeyNotSet
        }
        
        // Convert image to base64 (use lower quality for faster processing)
        guard let imageData = image.jpegData(compressionQuality: 0.6) else {
            throw VisionError.imageConversionFailed
        }
        let base64Image = imageData.base64EncodedString()
        
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let prompt = """
        Look at this image and extract the person's name. The name is usually:
        - The largest text on the screen
        - Positioned near a profile picture
        - At the top of a contact card or profile
        
        Return ONLY the name as plain text, nothing else. If you can't find a name, return "NO_NAME_FOUND".
        """
        
        let requestBody: [String: Any] = [
            "model": "gpt-4o-mini", // Use mini for faster/cheaper auto-detection
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": prompt
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)"
                            ]
                        ]
                    ]
                ]
            ],
            "temperature": 0.1,
            "max_tokens": 50 // Only need the name
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        // Make the request
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VisionError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorData = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data) {
                throw VisionError.apiError(errorData.error.message)
            }
            throw VisionError.httpError(httpResponse.statusCode)
        }
        
        // Parse response
        let chatResponse = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        
        guard let content = chatResponse.choices.first?.message.content else {
            return nil
        }
        
        let name = content.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if name.isEmpty || name == "NO_NAME_FOUND" {
            return nil
        }
        
        return name
    }
    
    // MARK: - Vision Error Types
    
    enum VisionError: LocalizedError {
        case apiKeyNotSet
        case invalidResponse
        case httpError(Int)
        case apiError(String)
        case invalidJSON
        case imageConversionFailed
        
        var errorDescription: String? {
            switch self {
            case .apiKeyNotSet:
                return "OpenAI API key is not set. Please add your API key in the app settings."
            case .invalidResponse:
                return "Invalid response from OpenAI API."
            case .httpError(let code):
                return "OpenAI API returned error code: \(code)"
            case .apiError(let message):
                return message
            case .invalidJSON:
                return "Failed to parse extracted data. Please try again."
            case .imageConversionFailed:
                return "Failed to process image. Please try again."
            }
        }
    }
    
    // MARK: - Chat Completion Response Models
    
    private struct ChatCompletionResponse: Codable {
        let choices: [ChatChoice]
        
        struct ChatChoice: Codable {
            let message: ChatMessage
        }
        
        struct ChatMessage: Codable {
            let content: String
        }
    }
}

