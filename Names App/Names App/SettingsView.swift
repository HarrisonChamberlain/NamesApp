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
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Header
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Settings")
                                .font(AppTypography.largeTitle)
                                .foregroundColor(AppColors.textPrimary)
                            Text("Configure your app preferences")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(.horizontal, AppSpacing.xs)

                        // API Key Card
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                HStack {
                                    SectionLabel(text: "OpenAI API Key")
                                    Spacer()
                                    Button(action: { showAPIKey.toggle() }) {
                                        Image(systemName: showAPIKey ? "eye.slash" : "eye")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(AppColors.terracotta)
                                    }
                                }

                                if showAPIKey {
                                    TextField("sk-...", text: $apiKey)
                                        .font(.system(size: 14, design: .monospaced))
                                        .autocapitalization(.none)
                                        .autocorrectionDisabled()
                                        .textContentType(.password)
                                        .padding(AppSpacing.md)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(AppColors.warmCream)
                                        )
                                } else {
                                    SecureField("sk-...", text: $apiKey)
                                        .font(.system(size: 14, design: .monospaced))
                                        .autocapitalization(.none)
                                        .autocorrectionDisabled()
                                        .textContentType(.password)
                                        .padding(AppSpacing.md)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(AppColors.warmCream)
                                        )
                                }

                                Text("Required for voice transcription and AI-powered features")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Save Button
                        PrimaryButton(
                            title: isSaving ? "Saving..." : "Save API Key",
                            icon: "key.fill",
                            isEnabled: !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSaving
                        ) {
                            saveAPIKey()
                        }

                        // Delete Button
                        if let existingKey = KeychainHelper.get(forKey: "OpenAIAPIKey"), !existingKey.isEmpty {
                            Button(action: deleteAPIKey) {
                                HStack {
                                    Spacer()
                                    HStack(spacing: 6) {
                                        Image(systemName: "trash")
                                            .font(.system(size: 13, weight: .medium))
                                        Text("Delete API Key")
                                            .font(AppTypography.callout)
                                    }
                                    .foregroundColor(AppColors.error)
                                    Spacer()
                                }
                                .padding(.vertical, AppSpacing.lg)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(AppColors.error.opacity(0.06))
                                )
                            }
                        }

                        // Instructions
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "How to get your API key")

                                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                    instructionStep(number: "1", text: "Visit platform.openai.com/api-keys")
                                    instructionStep(number: "2", text: "Sign in or create an account")
                                    instructionStep(number: "3", text: "Create a new API key")
                                    instructionStep(number: "4", text: "Copy and paste it above")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                    .padding(.bottom, AppSpacing.xxxl)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { loadAPIKey() }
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

    private func instructionStep(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            Text(number)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 22, height: 22)
                .background(
                    Circle()
                        .fill(AppColors.terracotta.opacity(0.7))
                )
            Text(text)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
        }
    }

    private func loadAPIKey() {
        if let key = KeychainHelper.get(forKey: "OpenAIAPIKey") {
            apiKey = key
        }
    }

    private func saveAPIKey() {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { return }

        guard trimmedKey.hasPrefix("sk-") else {
            errorMessage = "API key format appears invalid. OpenAI API keys typically start with 'sk-'"
            showErrorAlert = true
            return
        }

        isSaving = true

        let success = KeychainHelper.save(trimmedKey, forKey: "OpenAIAPIKey")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            isSaving = false
            if success {
                showSuccessAlert = true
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
