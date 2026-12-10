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
    @State private var selectedCategoryIds: Set<UUID> = []
    @State private var selectedTier: RelationshipTier = .remember
    @State private var selectedCloseness: Closeness? = nil
    @State private var whyTheyMatter: String = ""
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
                                TextField("", text: $name, prompt: Text("Enter name").foregroundColor(AppColors.textTertiary))
                                    .font(AppTypography.title)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }

                        // Relationship Tier
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "How Do I Want to Invest?")

                                VStack(spacing: AppSpacing.sm) {
                                    ForEach(RelationshipTier.allCases, id: \.self) { tier in
                                        Button(action: {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                selectedTier = tier
                                            }
                                        }) {
                                            HStack(spacing: AppSpacing.md) {
                                                Image(systemName: tier.icon)
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundColor(selectedTier == tier ? .white : AppColors.terracotta)
                                                    .frame(width: 28, height: 28)
                                                    .background(
                                                        RoundedRectangle(cornerRadius: 7)
                                                            .fill(selectedTier == tier ? AppColors.terracotta : AppColors.terracottaLight)
                                                    )

                                                Text(tier.label)
                                                    .font(AppTypography.callout)
                                                    .foregroundColor(AppColors.textPrimary)

                                                Spacer()

                                                if selectedTier == tier {
                                                    Image(systemName: "checkmark")
                                                        .font(.system(size: 12, weight: .bold))
                                                        .foregroundColor(AppColors.terracotta)
                                                }
                                            }
                                            .padding(AppSpacing.sm)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(selectedTier == tier ? AppColors.terracottaLight : Color.clear)
                                            )
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }

                        // How close are we?
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "How Close Are We?")

                                HStack(spacing: AppSpacing.sm) {
                                    // Not set
                                    Button(action: {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedCloseness = nil
                                        }
                                    }) {
                                        Text("—")
                                            .font(AppTypography.caption)
                                            .foregroundColor(selectedCloseness == nil ? .white : AppColors.textTertiary)
                                            .frame(width: 36, height: 36)
                                            .background(
                                                Circle()
                                                    .fill(selectedCloseness == nil ? AppColors.textTertiary : AppColors.inputBackground)
                                            )
                                    }

                                    ForEach(Closeness.allCases, id: \.self) { level in
                                        let isSelected = selectedCloseness == level
                                        let color: Color = {
                                            switch level {
                                            case .inner: return AppColors.terracotta
                                            case .middle: return AppColors.sage
                                            case .outer: return AppColors.dustyBlue
                                            }
                                        }()
                                        Button(action: {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                selectedCloseness = level
                                            }
                                        }) {
                                            VStack(spacing: 3) {
                                                Image(systemName: level.icon)
                                                    .font(.system(size: 18, weight: .medium))
                                                    .foregroundColor(isSelected ? .white : color)
                                                    .frame(width: 36, height: 36)
                                                    .background(
                                                        Circle()
                                                            .fill(isSelected ? color : color.opacity(0.12))
                                                    )
                                                Text(level.label)
                                                    .font(AppTypography.caption2)
                                                    .foregroundColor(isSelected ? color : AppColors.textTertiary)
                                            }
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }

                                Text("How close is this relationship right now?")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Categories (multi-select)
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "Categories")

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

                                Text("Select all that apply")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Why they matter (only show for non-remember tiers)
                        if selectedTier != .remember {
                            WarmCard {
                                VStack(alignment: .leading, spacing: AppSpacing.md) {
                                    SectionLabel(text: "Why They Matter Right Now")
                                    TextField("", text: $whyTheyMatter, prompt: Text("e.g. \"I want to build a real friendship here\"").foregroundColor(AppColors.textTertiary), axis: .vertical)
                                        .font(AppTypography.body)
                                        .foregroundColor(AppColors.textPrimary)
                                        .lineLimit(2...4)
                                        .padding(AppSpacing.md)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(AppColors.inputBackground)
                                        )
                                }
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
                                    TextField("", text: $whereMet, prompt: Text("Church, work, event...").foregroundColor(AppColors.textTertiary))
                                        .font(AppTypography.body)
                                        .foregroundColor(AppColors.textPrimary)
                                }
                                .padding(AppSpacing.md)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.inputBackground)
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
                                        TextField("", text: Binding(
                                            get: { keyFacts[index] },
                                            set: { keyFacts[index] = $0 }
                                        ), prompt: Text("Enter a key fact").foregroundColor(AppColors.textTertiary))
                                        .font(AppTypography.body)
                                        .foregroundColor(AppColors.textPrimary)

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
                                            .fill(AppColors.inputBackground)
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

                        // Notes
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Notes")
                                TextEditor(text: $notes)
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .frame(minHeight: 100)
                                    .scrollContentBackground(.hidden)
                                    .padding(AppSpacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.inputBackground)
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

        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            notesContent.append(trimmedNotes)
        }

        let formattedNotes = notesContent.isEmpty ? "" : notesContent.joined(separator: "\n")
        let trimmedWhereMet = whereMet.trimmingCharacters(in: .whitespacesAndNewlines)
        let categoryArray = Array(selectedCategoryIds)

        let person = Person(
            name: trimmedName,
            notes: formattedNotes,
            groupId: categoryArray.first,
            categoryIds: categoryArray,
            relationshipTier: selectedTier,
            closeness: selectedCloseness,
            whyTheyMatter: whyTheyMatter,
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
