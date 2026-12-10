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
    @ObservedObject private var cloudKit = CloudKitManager.shared
    @StateObject private var namesVM = NamesViewModel()
    @StateObject private var groupsVM = GroupsViewModel()
    @State private var showingExportSheet = false
    @State private var exportURL: URL?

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

                        // iCloud Sync
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "iCloud Sync")

                                HStack(spacing: AppSpacing.md) {
                                    Image(systemName: cloudKit.isCloudAvailable ? "checkmark.icloud.fill" : "xmark.icloud")
                                        .font(.system(size: 20))
                                        .foregroundColor(cloudKit.isCloudAvailable ? AppColors.sage : AppColors.error)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(cloudKit.isCloudAvailable ? "iCloud Connected" : "iCloud Not Available")
                                            .font(AppTypography.body)
                                            .foregroundColor(AppColors.textPrimary)

                                        if let lastSync = cloudKit.lastSyncDate {
                                            Text("Last synced: \(lastSync, style: .relative) ago")
                                                .font(AppTypography.caption2)
                                                .foregroundColor(AppColors.textTertiary)
                                        }
                                    }
                                }

                                if let error = cloudKit.syncError {
                                    Text(error)
                                        .font(AppTypography.caption)
                                        .foregroundColor(AppColors.error)
                                }

                                HStack(spacing: AppSpacing.md) {
                                    Button(action: {
                                        cloudKit.checkCloudStatus()
                                        Task {
                                            // Small delay to let status check complete
                                            try? await Task.sleep(nanoseconds: 500_000_000)
                                            await cloudKit.syncAll(
                                                people: namesVM.allPeople(),
                                                groups: groupsVM.groups
                                            )
                                        }
                                    }) {
                                        HStack(spacing: 5) {
                                            if cloudKit.isSyncing {
                                                ProgressView()
                                                    .scaleEffect(0.8)
                                            } else {
                                                Image(systemName: "arrow.triangle.2.circlepath")
                                                    .font(.system(size: 12, weight: .medium))
                                            }
                                            Text("Sync Now")
                                                .font(AppTypography.callout)
                                        }
                                        .foregroundColor(AppColors.sage)
                                        .padding(.horizontal, AppSpacing.lg)
                                        .padding(.vertical, AppSpacing.sm)
                                        .background(
                                            Capsule()
                                                .fill(AppColors.sageLight)
                                        )
                                    }
                                    .disabled(cloudKit.isSyncing || !cloudKit.isCloudAvailable)
                                }

                                Text("Sync your people and groups to iCloud. Share groups with others from the group edit screen.")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Backup
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "Backup Data")

                                Button(action: exportBackup) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "square.and.arrow.up")
                                            .font(.system(size: 14, weight: .medium))
                                        Text("Export Backup")
                                            .font(AppTypography.callout)
                                    }
                                    .foregroundColor(AppColors.terracotta)
                                    .padding(.horizontal, AppSpacing.lg)
                                    .padding(.vertical, AppSpacing.sm)
                                    .background(
                                        Capsule()
                                            .fill(AppColors.terracottaLight)
                                    )
                                }

                                Text("Saves all your people, groups, and notes as a file you can keep in iCloud Drive or email to yourself.")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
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
            .onAppear {
                loadAPIKey()
                cloudKit.checkCloudStatus()
            }
            .alert("API Key Saved", isPresented: $showSuccessAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Your API key has been saved securely.")
            }
            .sheet(isPresented: $showingExportSheet) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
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

    private func exportBackup() {
        let people = DataPersistence.shared.loadPeople()
        let groups = DataPersistence.shared.loadGroups()

        struct Backup: Codable {
            let people: [Person]
            let groups: [Group]
            let exportDate: Date
        }

        let backup = Backup(people: people, groups: groups, exportDate: Date())

        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(backup)

            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("NameTag_Backup_\(Date().formatted(.dateTime.year().month().day())).json")
            try data.write(to: tempURL)
            exportURL = tempURL
            showingExportSheet = true
        } catch {
            errorMessage = "Failed to create backup: \(error.localizedDescription)"
            showErrorAlert = true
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

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    SettingsView()
}
