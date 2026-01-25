//
//  OCRService.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import Foundation
import Vision
import UIKit
import CoreImage

class OCRService {
    static let shared = OCRService()
    
    private init() {}
    
    func recognizeText(in image: UIImage, completion: @escaping (Result<String, Error>) -> Void) {
        recognizeTextWithObservations(in: image) { result in
            switch result {
            case .success(let (text, _)):
                completion(.success(text))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    /// Recognizes text and returns both the full text and observations with positions
    func recognizeTextWithObservations(in image: UIImage, completion: @escaping (Result<(String, [VNRecognizedTextObservation]), Error>) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(.failure(OCRError.invalidImage))
            return
        }
        
        let request = VNRecognizeTextRequest { request, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                completion(.success(("", [])))
                return
            }
            
            let recognizedStrings = observations.compactMap { observation in
                observation.topCandidates(1).first?.string
            }
            
            let fullText = recognizedStrings.joined(separator: "\n")
            
            // Try to un-mirror backwards text before returning
            let correctedText = self.unMirrorText(fullText)
            
            completion(.success((correctedText, observations)))
        }
        
        // Use accurate recognition for better results
        request.recognitionLevel = .accurate
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            completion(.failure(error))
        }
    }
    
    func extractNames(from text: String) -> [String] {
        return extractNames(from: text, observations: nil, profilePictureLocation: nil)
    }
    
    /// Detects if text appears to be backwards/mirrored and corrects it
    private func unMirrorText(_ text: String) -> String {
        // Process line by line - names are usually on individual lines
        let lines = text.components(separatedBy: CharacterSet.newlines)
        let correctedLines = lines.map { line -> String in
            let trimmed = line.trimmingCharacters(in: CharacterSet.whitespaces)
            guard !trimmed.isEmpty else { return line }
            
            // Check if line looks backwards by reversing and comparing
            let reversed = String(trimmed.reversed())
            
            // Heuristics to detect backwards text:
            // 1. Original starts with lowercase and ends with uppercase (backwards pattern)
            let startsLowerEndsUpper = trimmed.first?.isLowercase == true && trimmed.last?.isUppercase == true
            
            // 2. Reversed starts with uppercase (proper name pattern)
            let reversedStartsUpper = reversed.first?.isUppercase == true
            
            // 3. Original has numbers mixed with letters (like "ven168" = "Andrea" backwards)
            let hasMixedNumbers = trimmed.contains(where: { $0.isNumber }) && 
                                 trimmed.filter { $0.isLetter }.count >= 3
            
            // 4. Reversed looks more like a name (mostly letters, proper capitalization)
            let reversedIsNameLike = Double(reversed.filter { $0.isLetter || $0.isWhitespace }.count) >= Double(reversed.count) * 0.7 &&
                                    reversed.components(separatedBy: " ").filter { word in
                                        !word.isEmpty && word.first?.isUppercase == true
                                    }.count > 0
            
            // If it looks backwards, use reversed version
            if (startsLowerEndsUpper && reversedStartsUpper) || 
               (hasMixedNumbers && reversedIsNameLike && reversedStartsUpper) {
                return reversed
            }
            
            // Also check if the whole line reversed makes more sense
            let originalWords = trimmed.components(separatedBy: " ").filter { !$0.isEmpty }
            let reversedWords = reversed.components(separatedBy: " ").filter { !$0.isEmpty }
            
            let originalCapitals = originalWords.filter { $0.first?.isUppercase == true }.count
            let reversedCapitals = reversedWords.filter { $0.first?.isUppercase == true }.count
            
            // If reversed has significantly more proper capitalization, use it
            if reversedCapitals > originalCapitals + 1 {
                return reversed
            }
            
            return line
        }
        
        return correctedLines.joined(separator: "\n")
    }
    
    /// Extracts the most likely name from text, considering position relative to profile picture
    func extractNames(from text: String, observations: [VNRecognizedTextObservation]?, profilePictureLocation: CGRect?) -> [String] {
        // First, try to un-mirror any backwards text
        let correctedText = unMirrorText(text)
        
        // Common UI words that are definitely not names
        let excludedWords: Set<String> = [
            "friends", "friend", "followers", "following", "follow", "message", "messages",
            "like", "comment", "share", "post", "posts", "photos", "about", "photos",
            "videos", "reels", "stories", "more", "see", "view", "all", "search",
            "home", "watch", "marketplace", "groups", "menu", "menu", "notifications",
            "settings", "privacy", "help", "support", "terms", "policy", "facebook",
            "instagram", "twitter", "linkedin", "edit", "add", "create", "save",
            "cancel", "delete", "remove", "update", "change", "done", "next", "back",
            "profile", "account", "page", "group", "event", "page", "public", "private",
            "public figure", "verified", "page", "community", "business", "official",
            // Church-related titles and terms
            "priesthood", "elder", "bishop", "president", "sister", "brother",
            "deacon", "teacher", "priest", "pastor", "reverend", "minister",
            "missionary", "mission", "ward", "stake", "branch", "district",
            "relief society", "young women", "young men", "primary", "sunday school",
            "seminary", "institute", "temple", "chapel", "church", "congregation",
            "catholic", "protestant", "lutheran", "methodist", "baptist", "mormon",
            "lds", "catholic church", "first presidency", "quorum", "council"
        ]
        
        // Label phrases that indicate the following text is not a name
        let labelPhrases: [String] = [
            "phone number", "phone", "mobile", "cell", "telephone", "call",
            "email", "e-mail", "email address", "contact email",
            "address", "home address", "location", "city", "state", "zip",
            "birthday", "birth date", "date of birth", "born",
            "website", "url", "link", "www",
            "joined", "member since", "since",
            "bio", "biography", "about me", "about",
            "work", "workplace", "employer", "company", "occupation", "job",
            "education", "school", "university", "college",
            "relationship", "relationship status", "married", "single",
            "mutual friends", "mutual", "friends in common",
            "follow", "following", "followers",
            "contact", "contact info", "contact information",
            "age", "years old"
        ]
        
        // Helper function to check if a string is a phone number
        func isPhoneNumber(_ text: String) -> Bool {
            // Remove common phone number characters
            let cleaned = text.replacingOccurrences(of: "[()-+ .]", with: "", options: String.CompareOptions.regularExpression)
            // Check if it's mostly digits and a reasonable phone number length (7-15 digits)
            let digitCount = cleaned.filter { $0.isNumber }.count
            let isMostlyDigits = Double(digitCount) / Double(max(cleaned.count, 1)) > 0.7
            return isMostlyDigits && digitCount >= 7 && digitCount <= 15
        }
        
        // Helper function to check if a string is an email
        func isEmail(_ text: String) -> Bool {
            return text.contains("@") && text.contains(".")
        }
        
        // Helper function to check if a string is a URL
        func isURL(_ text: String) -> Bool {
            return text.lowercased().contains("http") || text.lowercased().contains("www.") || text.contains("://")
        }
        
        // Helper function to check if a string contains too many numbers (not a name)
        func hasTooManyNumbers(_ text: String) -> Bool {
            let numberCount = text.filter { $0.isNumber }.count
            return Double(numberCount) / Double(max(text.count, 1)) > 0.3 // More than 30% numbers
        }
        
        // Helper function to check if a string is a date
        func isDate(_ text: String) -> Bool {
            let datePatterns = [
                "\\d{1,2}[/-]\\d{1,2}[/-]\\d{2,4}", // MM/DD/YYYY or MM-DD-YYYY
                "\\d{4}[/-]\\d{1,2}[/-]\\d{1,2}", // YYYY/MM/DD
                "(january|february|march|april|may|june|july|august|september|october|november|december)", // Month names
            ]
            for pattern in datePatterns {
                if text.range(of: pattern, options: [String.CompareOptions.regularExpression, String.CompareOptions.caseInsensitive]) != nil {
                    return true
                }
            }
            return false
        }
        
        // Split text into lines
        let lines = correctedText.components(separatedBy: CharacterSet.newlines)
            .map { $0.trimmingCharacters(in: CharacterSet.whitespaces) }
            .filter { !$0.isEmpty }
        
        struct NameCandidate {
            let text: String
            let score: Double
            let observation: VNRecognizedTextObservation?
        }
        
        var candidates: [NameCandidate] = []
        
        for (index, line) in lines.enumerated() {
            let lowercased = line.lowercased()
            
            // Skip if it's a known UI element
            if excludedWords.contains(lowercased) || excludedWords.contains(where: { lowercased.contains($0) }) {
                continue
            }
            
            // Skip if the line contains a label phrase (like "phone number:", "email:", etc.)
            if labelPhrases.contains(where: { lowercased.contains($0) }) {
                continue
            }
            
            // Also check if the previous line was a label phrase (the actual data might be on the next line)
            if index > 0 {
                let previousLineLowercased = lines[index - 1].lowercased()
                if labelPhrases.contains(where: { previousLineLowercased.contains($0) }) {
                    continue
                }
            }
            
            // Skip if it's clearly a phone number
            if isPhoneNumber(line) {
                continue
            }
            
            // Skip if it's an email
            if isEmail(line) {
                continue
            }
            
            // Skip if it's a URL
            if isURL(line) {
                continue
            }
            
            // Skip if it's a date
            if isDate(line) {
                continue
            }
            
            // Remove common non-name prefixes/suffixes
            let cleaned = line
                .replacingOccurrences(of: "^\\d+\\.?\\s*", with: "", options: String.CompareOptions.regularExpression) // Remove leading numbers
                .replacingOccurrences(of: "\\s*-\\s*", with: " ", options: String.CompareOptions.regularExpression) // Replace dashes with spaces
                .trimmingCharacters(in: CharacterSet.whitespaces)
            
            // Skip if too short or too long
            guard cleaned.count >= 2 && cleaned.count <= 50 else { continue }
            
            // Must start with capital letter (for names)
            guard cleaned.first?.isUppercase == true else { continue }
            
            // Skip if it has too many numbers (likely not a name)
            if hasTooManyNumbers(cleaned) {
                continue
            }
            
            // Check if it contains mostly letters and spaces
            let letterCount = cleaned.filter { $0.isLetter || $0.isWhitespace }.count
            guard Double(letterCount) / Double(cleaned.count) > 0.7 else { continue }
            
            // Additional checks for phone number patterns that might slip through
            // Check for patterns like (555) 123-4567 or 555-123-4567
            if cleaned.range(of: #"\(\d{3}\)|^\d{3}-\d{3}"#, options: String.CompareOptions.regularExpression) != nil {
                continue
            }
            
            // Calculate score based on various factors
            var score: Double = 0.0
            
            // Score: Position in text (earlier = higher score, names usually appear first)
            score += Double(100 - index * 5)
            
            // Score: Length preference (names are usually 3-25 characters)
            if cleaned.count >= 3 && cleaned.count <= 25 {
                score += 20.0
            }
            
            // Score: Contains space (first and last name)
            if cleaned.contains(" ") {
                score += 15.0
                // Bonus if exactly one space (typical first + last name)
                if cleaned.components(separatedBy: " ").count == 2 {
                    score += 10.0
                }
            }
            
            // Score: All words start with capitals (proper name formatting)
            let words = cleaned.components(separatedBy: " ")
            if words.allSatisfy({ !$0.isEmpty && $0.first?.isUppercase == true }) {
                score += 15.0
            }
            
            // Score: No numbers (names rarely have numbers)
            if !cleaned.contains(where: { $0.isNumber }) {
                score += 10.0
            }
            
            // Score: Position relative to profile picture if available
            if let observations = observations,
               let profileRect = profilePictureLocation,
               index < observations.count {
                let observation = observations[index]
                let textRect = observation.boundingBox
                
                // Calculate distance from profile picture (normalized coordinates, 0-1)
                let profileCenterX = profileRect.midX
                let profileCenterY = profileRect.midY
                let textCenterX = textRect.midX
                let textCenterY = textRect.midY
                
                let distance = sqrt(pow(textCenterX - profileCenterX, 2) + pow(textCenterY - profileCenterY, 2))
                
                // Text close to profile picture gets bonus
                if distance < 0.3 {
                    score += 30.0
                } else if distance < 0.5 {
                    score += 15.0
                }
                
                // Text that's to the right of profile picture (typical name location) gets bonus
                if textCenterX > profileCenterX && abs(textCenterY - profileCenterY) < 0.2 {
                    score += 25.0
                }
                
                // Larger text size (names are often bold/larger)
                let textArea = textRect.width * textRect.height
                if textArea > 0.01 { // Larger than 1% of image
                    score += 10.0
                }
                
                candidates.append(NameCandidate(text: cleaned, score: score, observation: observation))
            } else {
                candidates.append(NameCandidate(text: cleaned, score: score, observation: nil))
            }
        }
        
        // Sort by score (highest first)
        candidates.sort { $0.score > $1.score }
        
        // Return top candidates (removing duplicates)
        var uniqueNames: [String] = []
        for candidate in candidates {
            if !uniqueNames.contains(where: { $0.lowercased() == candidate.text.lowercased() }) {
                uniqueNames.append(candidate.text)
                // Only return top 3 candidates
                if uniqueNames.count >= 3 {
                    break
                }
            }
        }
        
        return uniqueNames
    }
    
    /// Detects and extracts a profile picture from an image (e.g., Facebook profile screenshot)
    /// Uses face detection and circular region detection to find profile pictures
    /// Fixes image orientation by redrawing it in .up orientation
    /// This ensures consistent coordinate space for Vision framework processing
    private func fixImageOrientation(_ image: UIImage) -> UIImage {
        // If already in correct orientation, return as-is
        if image.imageOrientation == .up {
            return image
        }
        
        // Redraw the image in .up orientation
        // This preserves the visual appearance while normalizing coordinates
        guard let cgImage = image.cgImage else {
            return image
        }
        
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        guard let context = UIGraphicsGetCurrentContext() else {
            UIGraphicsEndImageContext()
            return image
        }
        
        // Apply the correct transformation based on orientation
        switch image.imageOrientation {
        case .right:
            context.translateBy(x: image.size.width, y: 0)
            context.rotate(by: .pi / 2)
        case .left:
            context.translateBy(x: 0, y: image.size.height)
            context.rotate(by: -.pi / 2)
        case .down:
            context.translateBy(x: image.size.width, y: image.size.height)
            context.rotate(by: .pi)
        case .upMirrored:
            context.translateBy(x: image.size.width, y: 0)
            context.scaleBy(x: -1, y: 1)
        case .rightMirrored:
            context.translateBy(x: image.size.width, y: image.size.height)
            context.rotate(by: .pi / 2)
            context.scaleBy(x: -1, y: 1)
        case .leftMirrored:
            context.translateBy(x: 0, y: image.size.height)
            context.rotate(by: -.pi / 2)
            context.scaleBy(x: -1, y: 1)
        case .downMirrored:
            context.translateBy(x: image.size.width, y: 0)
            context.rotate(by: .pi)
            context.scaleBy(x: -1, y: 1)
        default:
            break
        }
        
        context.draw(cgImage, in: CGRect(origin: .zero, size: image.size))
        let normalizedImage = UIGraphicsGetImageFromCurrentImageContext() ?? image
        UIGraphicsEndImageContext()
        
        return normalizedImage
    }
    
    func extractProfilePicture(from image: UIImage, completion: @escaping (Result<UIImage?, Error>) -> Void) {
        // Store original orientation to preserve it in the final image
        let originalOrientation = image.imageOrientation
        
        // Fix orientation first to ensure consistent coordinate space for processing
        let normalizedImage = fixImageOrientation(image)
        guard let cgImage = normalizedImage.cgImage else {
            completion(.success(nil))
            return
        }
        
        // First try to detect faces - this is the primary method for profile pictures
        let faceRequest = VNDetectFaceRectanglesRequest { request, error in
            if let error = error {
                print("⚠️ Face detection error: \(error.localizedDescription)")
                // Don't fall back to rectangle detection - it picks up text
                // Just return nil if face detection fails
                completion(.success(nil))
                return
            }
            
            guard let observations = request.results as? [VNFaceObservation],
                  !observations.isEmpty else {
                print("⚠️ No faces detected in image")
                // Don't fall back to rectangle detection - it picks up text
                // Just return nil if no faces found
                completion(.success(nil))
                return
            }
            
            print("✅ Found \(observations.count) face(s)")
            
            // Find the largest face (likely the profile picture)
            let largestFace = observations.max { face1, face2 in
                let area1 = face1.boundingBox.width * face1.boundingBox.height
                let area2 = face2.boundingBox.width * face2.boundingBox.height
                return area1 < area2
            }
            
            guard let face = largestFace else {
                completion(.success(nil))
                return
            }
            
            // Convert normalized coordinates to image coordinates
            // Note: CGImage always uses .up orientation, so we work in that space
            let imageWidth = CGFloat(cgImage.width)
            let imageHeight = CGFloat(cgImage.height)
            
            // Vision framework uses bottom-left origin, UIKit uses top-left
            let boundingBox = face.boundingBox
            let x = boundingBox.origin.x * imageWidth
            let y = (1 - boundingBox.origin.y - boundingBox.height) * imageHeight
            let width = boundingBox.width * imageWidth
            let height = boundingBox.height * imageHeight
            
            // Account for image orientation - if image is rotated, we need to adjust coordinates
            // But since we're working with CGImage directly, it's always in .up orientation
            
            // Expand around the face to capture the circular profile picture
            // Profile pictures are typically circular and need more space around the face
            let faceCenterX = x + width / 2
            let faceCenterY = y + height / 2
            let faceSize = max(width, height)
            
            // Expand 2.8x to capture the full circular profile picture
            // This ensures we get the full circle including hair, shoulders, etc.
            let expansionFactor: CGFloat = 2.8
            let profilePicSize = faceSize * expansionFactor
            
            // Limit to maximum 50% of image size (increased to capture larger profile pics)
            let maxSize = min(imageWidth, imageHeight) * 0.5
            let finalSize = min(profilePicSize, maxSize)
            let halfSize = finalSize / 2
            
            // Create square crop centered on the face
            var cropRect = CGRect(
                x: faceCenterX - halfSize,
                y: faceCenterY - halfSize,
                width: finalSize,
                height: finalSize
            )
            
            // Adjust if we go outside image bounds
            if cropRect.origin.x < 0 {
                cropRect.origin.x = 0
            }
            if cropRect.origin.y < 0 {
                cropRect.origin.y = 0
            }
            if cropRect.maxX > imageWidth {
                cropRect.origin.x = imageWidth - finalSize
            }
            if cropRect.maxY > imageHeight {
                cropRect.origin.y = imageHeight - finalSize
            }
            
            // Final safety check - ensure it's still within bounds and square
            cropRect.origin.x = max(0, min(cropRect.origin.x, imageWidth - finalSize))
            cropRect.origin.y = max(0, min(cropRect.origin.y, imageHeight - finalSize))
            cropRect.size.width = finalSize
            cropRect.size.height = finalSize
            
            let squareRect = cropRect
            
            // Crop the image with high quality
            if let croppedCGImage = cgImage.cropping(to: squareRect) {
                // Use the normalized image scale for better quality
                let scale = normalizedImage.scale > 0 ? normalizedImage.scale : 1.0
                
                // Check if original image was mirrored (front camera/selfie)
                // If it was mirrored, the normalization already un-mirrored it correctly
                // So we just use .up orientation which should display naturally
                let croppedImage = UIImage(cgImage: croppedCGImage, scale: scale, orientation: .up)
                
                print("✅ Successfully extracted profile picture: \(Int(croppedImage.size.width))x\(Int(croppedImage.size.height))")
                completion(.success(croppedImage))
            } else {
                print("❌ Failed to crop profile picture")
                completion(.success(nil))
            }
        }
        
        // Use more accurate face detection options
        faceRequest.revision = VNDetectFaceRectanglesRequestRevision3 // Latest revision for better accuracy
        
        // Also try face landmarks for better accuracy (optional, but helps with detection)
        let landmarksRequest = VNDetectFaceLandmarksRequest { request, error in
            // This is just to improve detection - we'll use the rectangles request results
        }
        landmarksRequest.revision = VNDetectFaceLandmarksRequestRevision3
        
        // Use high-quality image processing options for better face detection
        let handlerOptions: [VNImageOption: Any] = [
            .ciContext: CIContext(options: [.workingColorSpace: CGColorSpaceCreateDeviceRGB()])
        ]
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: handlerOptions)
        do {
            // Perform both requests - landmarks can help improve overall detection
            try handler.perform([faceRequest, landmarksRequest])
        } catch {
            print("❌ Error performing face detection: \(error.localizedDescription)")
            completion(.failure(error))
        }
    }
    
    /// Fallback method: Detects rectangular regions that might be profile pictures
    private func detectProfilePictureRectangle(in image: UIImage, completion: @escaping (Result<UIImage?, Error>) -> Void) {
        // Fix orientation first to ensure consistent coordinate space
        let normalizedImage = fixImageOrientation(image)
        guard let cgImage = normalizedImage.cgImage else {
            completion(.success(nil))
            return
        }
        
        let request = VNDetectRectanglesRequest { request, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let observations = request.results as? [VNRectangleObservation],
                  !observations.isEmpty else {
                completion(.success(nil))
                return
            }
            
            // Find square-ish rectangles in the top-left or center-left area (typical profile picture location)
            let imageWidth = CGFloat(cgImage.width)
            let imageHeight = CGFloat(cgImage.height)
            
            // Much stricter filtering to avoid picking up text boxes
            let candidateRectangles = observations.filter { observation in
                let rect = observation.boundingBox
                let x = rect.origin.x
                let y = rect.origin.y
                let width = rect.width
                let height = rect.height
                
                // Must be very square (tight aspect ratio for circular profile pics)
                let aspectRatio = width / height
                let isSquareish = aspectRatio >= 0.9 && aspectRatio <= 1.1 // Much tighter range
                
                // Must be in the left portion of the image (typical profile picture location)
                let isInLeftArea = x < 0.3 // Within left 30% of image (stricter)
                let isInTopArea = y > 0.6 // In upper portion (remember Vision uses bottom-left origin)
                
                // Check if it's a reasonable size (not too small or too large)
                let area = width * height
                // Profile pictures are usually 5-20% of image, not tiny text boxes
                let isReasonableSize = area > 0.05 && area < 0.20 // Stricter size range
                
                // ALL conditions must be met (not OR)
                return isSquareish && isInLeftArea && isInTopArea && isReasonableSize
            }
            
            guard let bestRectangle = candidateRectangles.max(by: { rect1, rect2 in
                let area1 = rect1.boundingBox.width * rect1.boundingBox.height
                let area2 = rect2.boundingBox.width * rect2.boundingBox.height
                return area1 < area2
            }) else {
                completion(.success(nil))
                return
            }
            
            // Convert normalized coordinates to image coordinates
            let boundingBox = bestRectangle.boundingBox
            let x = boundingBox.origin.x * imageWidth
            let y = (1 - boundingBox.origin.y - boundingBox.height) * imageHeight
            let width = boundingBox.width * imageWidth
            let height = boundingBox.height * imageHeight
            
            // Make it square for circular profile picture
            let size = max(width, height)
            let centerX = x + width / 2
            let centerY = y + height / 2
            
            let cropRect = CGRect(
                x: centerX - size / 2,
                y: centerY - size / 2,
                width: size,
                height: size
            )
            
            // Ensure within image bounds
            let finalRect = CGRect(
                x: max(0, min(cropRect.origin.x, imageWidth - size)),
                y: max(0, min(cropRect.origin.y, imageHeight - size)),
                width: min(size, imageWidth - max(0, cropRect.origin.x)),
                height: min(size, imageHeight - max(0, cropRect.origin.y))
            )
            
            // Crop the image with high quality
            if let croppedCGImage = cgImage.cropping(to: finalRect) {
                // Use the original image scale for better quality
                // Always use .up orientation since we're working in CGImage coordinate space
                let scale = image.scale > 0 ? image.scale : 1.0
                let croppedImage = UIImage(cgImage: croppedCGImage, scale: scale, orientation: .up)
                completion(.success(croppedImage))
            } else {
                completion(.success(nil))
            }
        }
        
        // Set minimum size for rectangles to detect (helps filter out small UI elements)
        // Make it more lenient for detecting circular/square profile pictures
        request.minimumAspectRatio = 0.9 // Tighter range for circles (more square)
        request.maximumAspectRatio = 1.1 // Tighter range for circles (more square)
        request.minimumSize = 0.06 // Lower threshold to catch profile pictures
        request.minimumConfidence = 0.3 // Lower confidence for better detection
        request.quadratureTolerance = 30 // Allow some tolerance for non-perfect rectangles
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            completion(.failure(error))
        }
    }
}

enum OCRError: Error {
    case invalidImage
    case recognitionFailed
}

