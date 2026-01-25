//
//  SettingsView.swift
//  Names App
//
//  Settings view for configuring app preferences including OpenAI API key
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var apiKey: String = ""
    @State private var isSaving: Bool = false
    @State private var showSuccessAlert: Bool = false
    @State private var showErrorAlert: Bool = false
    @State private var errorMessage: String = ""
    @State private var showAPIKey: Bool = false
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("OpenAI API Key")
                                .font(.headline)
                            Spacer()
                            Button(action: {
                                showAPIKey.toggle()
                            }) {
                                Image(systemName: showAPIKey ? "eye.slash.fill" : "eye.fill")
                                    .foregroundColor(.blue)
                            }
                        }
                        
                        if showAPIKey {
                            TextField("sk-...", text: $apiKey)
                                .textFieldStyle(.plain)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .textContentType(.password)
                        } else {
                            SecureField("sk-...", text: $apiKey)
                                .textFieldStyle(.plain)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .textContentType(.password)
                        }
                        
                        Text("Required for voice transcription and AI-powered features")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("API Configuration")
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("To get your API key:")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Text("1. Visit https://platform.openai.com/api-keys")
                            .font(.caption)
                        Text("2. Sign in or create an account")
                            .font(.caption)
                        Text("3. Create a new API key")
                            .font(.caption)
                        Text("4. Copy and paste it here")
                            .font(.caption)
                    }
                    .padding(.top, 4)
                }
                
                Section {
                    Button(action: {
                        saveAPIKey()
                    }) {
                        HStack {
                            if isSaving {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text("Save API Key")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.white)
                        .padding(.vertical, 8)
                    }
                    .listRowBackground(
                        (apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving) ?
                        Color.gray : Color.blue
                    )
                    .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
                }
                
                if let existingKey = KeychainHelper.get(forKey: "OpenAIAPIKey"), !existingKey.isEmpty {
                    Section {
                        Button(role: .destructive, action: {
                            deleteAPIKey()
                        }) {
                            Text("Delete API Key")
                                .frame(maxWidth: .infinity)
                                .foregroundColor(.red)
                        }
                    } footer: {
                        Text("Remove the stored API key from your device")
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                loadAPIKey()
            }
            .alert("API Key Saved", isPresented: $showSuccessAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Your API key has been saved securely.")
            }
            .alert("Error", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func loadAPIKey() {
        if let key = KeychainHelper.get(forKey: "OpenAIAPIKey") {
            apiKey = key
        }
    }
    
    private func saveAPIKey() {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            return
        }
        
        // Basic validation - OpenAI API keys typically start with "sk-"
        guard trimmedKey.hasPrefix("sk-") else {
            errorMessage = "API key format appears invalid. OpenAI API keys typically start with 'sk-'"
            showErrorAlert = true
            return
        }
        
        isSaving = true
        
        // Save to Keychain
        let success = KeychainHelper.save(trimmedKey, forKey: "OpenAIAPIKey")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            isSaving = false
            if success {
                showSuccessAlert = true
                // Also update OpenAIConfig for immediate use
                OpenAIConfig.setAPIKey(trimmedKey)
            } else {
                errorMessage = "Failed to save API key. Please try again."
                showErrorAlert = true
            }
        }
    }
    
    private func deleteAPIKey() {
        let success = KeychainHelper.delete(forKey: "OpenAIAPIKey")
        if success {
            apiKey = ""
            OpenAIConfig.setAPIKey("")
        }
    }
}

#Preview {
    SettingsView()
}

