//
//  ManualPersonEntryView.swift
//  Names App
//
//  Created for Manual Person Entry feature
//

import SwiftUI

struct ManualPersonEntryView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group?

    @Environment(\.dismiss) var dismiss

    @State private var name: String = ""
    @State private var selectedGroupId: UUID?
    @State private var whereMet: String = ""
    @State private var whenMet: Date = Date()
    @State private var hasWhenMet: Bool = false
    @State private var notes: String = ""
    @State private var keyFacts: [String] = [""]
    @State private var followUps: [String] = [""]

    init(viewModel: NamesViewModel, groupsViewModel: GroupsViewModel, group: Group? = nil) {
        self.viewModel = viewModel
        self.groupsViewModel = groupsViewModel
        self.group = group
        _selectedGroupId = State(initialValue: group?.id)
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Header
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("New Person")
                                .font(AppTypography.largeTitle)
                                .foregroundColor(AppColors.textPrimary)
                            Text("Enter their information below")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(.horizontal, AppSpacing.xs)

                        // Name
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Name")
                                TextField("Enter name", text: $name)
                                    .font(AppTypography.title)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }

                        // Group
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "Group")
                                groupSelector
                            }
                        }

                        // Where Met
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Where Met")
                                HStack(spacing: AppSpacing.sm) {
                                    Image(systemName: "mappin")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(AppColors.terracotta)
                                    TextField("Church, work, event...", text: $whereMet)
                                        .font(AppTypography.body)
                                }
                                .padding(AppSpacing.md)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.warmCream)
                                )
                            }
                        }

                        // When Met
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "When Met")

                                Toggle(isOn: $hasWhenMet) {
                                    HStack(spacing: AppSpacing.sm) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(AppColors.sage)
                                        Text("Set date")
                                            .font(AppTypography.body)
                                            .foregroundColor(AppColors.textPrimary)
                                    }
                                }
                                .tint(AppColors.sage)

                                if hasWhenMet {
                                    DatePicker("", selection: $whenMet, displayedComponents: .date)
                                        .datePickerStyle(.compact)
                                        .tint(AppColors.terracotta)
                                }
                            }
                        }

                        // Key Facts
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Key Facts")

                                ForEach(keyFacts.indices, id: \.self) { index in
                                    HStack(spacing: AppSpacing.sm) {
                                        Circle()
                                            .fill(AppColors.terracotta)
                                            .frame(width: 6, height: 6)
                                        TextField("Enter a key fact", text: Binding(
                                            get: { keyFacts[index] },
                                            set: { keyFacts[index] = $0 }
                                        ))
                                        .font(AppTypography.body)

                                        if keyFacts.count > 1 {
                                            Button(action: { keyFacts.remove(at: index) }) {
                                                Image(systemName: "minus.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundColor(AppColors.error.opacity(0.6))
                                            }
                                        }
                                    }
                                    .padding(AppSpacing.md)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(AppColors.warmCream)
                                    )
                                }

                                Button(action: { keyFacts.append("") }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "plus.circle")
                                            .font(.system(size: 14, weight: .medium))
                                        Text("Add Fact")
                                            .font(AppTypography.callout)
                                    }
                                    .foregroundColor(AppColors.terracotta)
                                }
                            }
                        }

                        // Follow-ups
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Follow-ups")

                                ForEach(followUps.indices, id: \.self) { index in
                                    HStack(spacing: AppSpacing.sm) {
                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(AppColors.amber)
                                        TextField("Enter a follow-up", text: Binding(
                                            get: { followUps[index] },
                                            set: { followUps[index] = $0 }
                                        ))
                                        .font(AppTypography.body)

                                        if followUps.count > 1 {
                                            Button(action: { followUps.remove(at: index) }) {
                                                Image(systemName: "minus.circle.fill")
                                                    .font(.system(size: 18))
                                                    .foregroundColor(AppColors.error.opacity(0.6))
                                            }
                                        }
                                    }
                                    .padding(AppSpacing.md)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(AppColors.warmCream)
                                    )
                                }

                                Button(action: { followUps.append("") }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "plus.circle")
                                            .font(.system(size: 14, weight: .medium))
                                        Text("Add Follow-up")
                                            .font(AppTypography.callout)
                                    }
                                    .foregroundColor(AppColors.amber)
                                }
                            }
                        }

                        // Notes
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Notes")
                                TextEditor(text: $notes)
                                    .font(AppTypography.body)
                                    .frame(minHeight: 100)
                                    .scrollContentBackground(.hidden)
                                    .padding(AppSpacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.warmCream)
                                    )
                            }
                        }

                        // Save
                        PrimaryButton(
                            title: "Save Person",
                            icon: "checkmark.circle.fill",
                            color: AppColors.sage,
                            isEnabled: isSaveButtonEnabled
                        ) {
                            savePerson()
                        }
                        .padding(.bottom, AppSpacing.xl)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    // MARK: - Group Selector

    private var groupSelector: some View {
        Menu {
            Button(action: { selectedGroupId = nil }) {
                HStack {
                    Text("No Group")
                    if selectedGroupId == nil { Image(systemName: "checkmark") }
                }
            }

            ForEach(groupsViewModel.groups) { groupOption in
                Button(action: { selectedGroupId = groupOption.id }) {
                    HStack {
                        Circle()
                            .fill(AppColors.groupColor(for: groupOption.color))
                            .frame(width: 12, height: 12)
                        Text(groupOption.name)
                        if selectedGroupId == groupOption.id {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: AppSpacing.md) {
                if let selectedGroupId = selectedGroupId,
                   let selectedGroup = groupsViewModel.getGroup(by: selectedGroupId) {
                    let groupColor = AppColors.groupColor(for: selectedGroup.color)
                    Circle()
                        .fill(groupColor)
                        .frame(width: 20, height: 20)
                    Text(selectedGroup.name)
                        .font(AppTypography.body)
                        .fontWeight(.medium)
                        .foregroundColor(AppColors.textPrimary)
                } else {
                    Circle()
                        .fill(AppColors.textTertiary.opacity(0.3))
                        .frame(width: 20, height: 20)
                    Text("No Group")
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textTertiary)
                }

                Spacer()

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppColors.warmCream)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - Logic

    private var isSaveButtonEnabled: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func savePerson() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        var notesContent: [String] = []

        let validKeyFacts = keyFacts.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for fact in validKeyFacts {
            notesContent.append("• \(fact)")
        }

        let validFollowUps = followUps.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for followUp in validFollowUps {
            notesContent.append("→ \(followUp)")
        }

        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            notesContent.append(trimmedNotes)
        }

        let formattedNotes = notesContent.isEmpty ? "" : notesContent.joined(separator: "\n")
        let trimmedWhereMet = whereMet.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalGroupId = selectedGroupId ?? group?.id

        let person = Person(
            name: trimmedName,
            notes: formattedNotes,
            groupId: finalGroupId,
            whereMet: trimmedWhereMet,
            whenMet: hasWhenMet ? whenMet : nil,
            lastContacted: Date()
        )

        viewModel.people.append(person)
        viewModel.savePeople()

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        dismiss()
    }
}

#Preview {
    ManualPersonEntryView(
        viewModel: NamesViewModel(),
        groupsViewModel: GroupsViewModel(),
        group: nil
    )
}
