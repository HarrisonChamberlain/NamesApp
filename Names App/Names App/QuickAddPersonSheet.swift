//
//  QuickAddPersonSheet.swift
//  Names App
//
//  Created for fast name-only add flow.
//

import SwiftUI

struct QuickAddPersonSheet: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group?

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isNameFocused: Bool

    @State private var name: String = ""
    @State private var quickNote: String = ""
    @State private var selectedCategoryIds: Set<UUID> = []
    @State private var showingVoiceCaptureSheet = false
    @State private var showingManualPersonEntry = false
    @State private var showingAddCategorySheet = false

    init(viewModel: NamesViewModel, groupsViewModel: GroupsViewModel, group: Group? = nil) {
        self.viewModel = viewModel
        self.groupsViewModel = groupsViewModel
        self.group = group
        if let g = group {
            _selectedCategoryIds = State(initialValue: [g.id])
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Quick Add")
                                TextField("", text: $name, prompt: Text("Type a name").foregroundColor(AppColors.textTertiary))
                                    .font(AppTypography.title2)
                                    .foregroundColor(AppColors.textPrimary)
                                    .focused($isNameFocused)
                                    .submitLabel(.next)

                                SectionLabel(text: "Quick Note")
                                TextEditor(text: $quickNote)
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .frame(minHeight: 100)
                                    .scrollContentBackground(.hidden)
                                    .padding(AppSpacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.inputBackground)
                                    )

                                Text("Need more details? Choose Manual Add below.")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                HStack {
                                    SectionLabel(text: "Categories")
                                    Spacer()
                                    Button {
                                        showingAddCategorySheet = true
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "plus.circle.fill")
                                                .font(.system(size: 12, weight: .semibold))
                                            Text("New")
                                                .font(AppTypography.caption)
                                        }
                                        .foregroundColor(AppColors.terracotta)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }

                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: AppSpacing.sm)], spacing: AppSpacing.sm) {
                                    ForEach(groupsViewModel.groups) { groupOption in
                                        let isSelected = selectedCategoryIds.contains(groupOption.id)
                                        let groupColor = AppColors.groupColor(for: groupOption.color)

                                        Button(action: {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                if isSelected {
                                                    selectedCategoryIds.remove(groupOption.id)
                                                } else {
                                                    selectedCategoryIds.insert(groupOption.id)
                                                }
                                            }
                                        }) {
                                            HStack(spacing: 6) {
                                                Circle()
                                                    .fill(groupColor)
                                                    .frame(width: 8, height: 8)
                                                Text(groupOption.name)
                                                    .font(AppTypography.caption)
                                                    .lineLimit(1)
                                            }
                                            .foregroundColor(isSelected ? .white : groupColor)
                                            .padding(.horizontal, AppSpacing.md)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule()
                                                    .fill(isSelected ? groupColor : groupColor.opacity(0.1))
                                            )
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }

                                Text("A person can belong to multiple categories")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        PrimaryButton(
                            title: "Add Name",
                            icon: "plus.circle.fill",
                            color: AppColors.terracotta,
                            isEnabled: isQuickAddEnabled
                        ) {
                            quickAddPerson()
                        }

                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Choose Add Method")

                                Button {
                                    showingManualPersonEntry = true
                                } label: {
                                    quickActionRow(
                                        icon: "square.and.pencil",
                                        title: "Manual Add",
                                        subtitle: "Open full details: where met, notes, groups, and more",
                                        color: AppColors.sage
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())

                                Button {
                                    showingVoiceCaptureSheet = true
                                } label: {
                                    quickActionRow(
                                        icon: "mic.fill",
                                        title: "Voice Add",
                                        subtitle: "Record and extract details automatically",
                                        color: AppColors.terracotta
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                    .padding(.bottom, AppSpacing.xl)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Add Person")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            .sheet(isPresented: $showingVoiceCaptureSheet) {
                VoiceCaptureSheet(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)
            }
            .sheet(isPresented: $showingManualPersonEntry) {
                ManualPersonEntryView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)
            }
            .sheet(isPresented: $showingAddCategorySheet) {
                AddGroupView(groupsViewModel: groupsViewModel)
            }
        }
    }

    private var isQuickAddEnabled: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !quickNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func quickAddPerson() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        let trimmedQuickNote = quickNote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuickNote.isEmpty else { return }

        let categoryArray = Array(selectedCategoryIds)
        viewModel.addPerson(
            name: trimmedName,
            groupId: categoryArray.first,
            categoryIds: categoryArray,
            notes: trimmedQuickNote
        )

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        dismiss()
    }

    private func quickActionRow(icon: String, title: String, subtitle: String, color: Color) -> some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(color)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text(subtitle)
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(AppColors.textTertiary)
        }
        .padding(.vertical, AppSpacing.xs)
    }
}

#Preview {
    QuickAddPersonSheet(
        viewModel: NamesViewModel(),
        groupsViewModel: GroupsViewModel(),
        group: nil
    )
}
