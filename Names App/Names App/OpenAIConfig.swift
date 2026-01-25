//
//  OpenAIConfig.swift
//  Names App
//
//  Helper file for OpenAI API key configuration
//

import Foundation

/// Configuration helper for OpenAI API key
/// 
/// API keys are stored securely in the iOS Keychain. Users can configure their
/// API key in the Settings view.
struct OpenAIConfig {
    /// Gets the OpenAI API key from Keychain
    /// - Returns: The API key string from Keychain, or empty string if not found
    static func getAPIKey() -> String {
        // Get API key from Keychain (secure storage)
        return KeychainHelper.get(forKey: "OpenAIAPIKey") ?? ""
    }
    
    /// Sets the API key in Keychain (secure storage)
    /// - Parameter key: The API key string to store
    static func setAPIKey(_ key: String) {
        if key.isEmpty {
            KeychainHelper.delete(forKey: "OpenAIAPIKey")
        } else {
            KeychainHelper.save(key, forKey: "OpenAIAPIKey")
        }
    }
    
    /// Checks if an API key is configured
    /// - Returns: True if a valid API key exists, false otherwise
    static func hasAPIKey() -> Bool {
        let key = getAPIKey()
        return !key.isEmpty && !key.hasPrefix("YOUR_")
    }
}

