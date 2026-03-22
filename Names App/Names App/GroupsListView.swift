//
//  GroupsListView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI

struct GroupsListView: View {
    @ObservedObject var groupsViewModel: GroupsViewModel
    @ObservedObject var namesViewModel: NamesViewModel
    @State private var showingAddGroup = false
    @State private var showingVoiceCaptureSheet = false
    @State private var showingManualPersonEntry = false
    @State private var showingSettings = false
    @State private var groupSortOrder: GroupSortOrder = .alphabetical

    enum GroupSortOrder: String, CaseIterable {
        case alphabetical = "A-Z"
        case byPeopleCount = "Most People"
    }

    private var sortedGroups: [Group] {
        switch groupSortOrder {
        case .alphabetical:
            return groupsViewModel.groups.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .byPeopleCount:
            return groupsViewModel.groups.sorted { namesViewModel.people(in: $0.id).count > namesViewModel.people(in: $1.id).count }
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: AppSpacing.xl) {
                        // Hero header
                        heroHeader
                            .padding(.top, AppSpacing.sm)

                        // All People card
                        allPeopleCard
                            .padding(.horizontal, AppSpacing.xl)

                        // Groups section
                        groupsSection
                            .padding(.horizontal, AppSpacing.xl)

                        // Bottom spacing for FAB
                        Spacer().frame(height: 80)
                    }
                }

                // Floating mic button
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        FloatingActionButton(icon: "mic.fill") {
                            showingVoiceCaptureSheet = true
                        }
                        .padding(.trailing, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.xl)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { showingManualPersonEntry = true }) {
                            Label("New Person", systemImage: "person.fill.badge.plus")
                        }
                        Button(action: { showingAddGroup = true }) {
                            Label("New Group", systemImage: "folder.badge.plus")
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(AppColors.terracotta)
                    }
                }
            }
            .sheet(isPresented: $showingAddGroup) {
                AddGroupView(groupsViewModel: groupsViewModel)
            }
            .sheet(isPresented: $showingVoiceCaptureSheet) {
                VoiceCaptureSheet(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)
            }
            .sheet(isPresented: $showingManualPersonEntry) {
                ManualPersonEntryView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)
            }
        }
    }

    // MARK: - Hero Header

    private var heroHeader: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Your People")
                .font(AppTypography.largeTitle)
                .foregroundColor(AppColors.textPrimary)

            let totalCount = namesViewModel.allPeople().count
            Text("\(totalCount) connection\(totalCount == 1 ? "" : "s") saved")
                .font(AppTypography.callout)
                .foregroundColor(AppColors.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.xl)
    }

    // MARK: - All People Card

    private var allPeopleCard: some View {
        NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)) {
            HStack(spacing: AppSpacing.lg) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.terracotta.opacity(0.15), AppColors.terracotta.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppColors.terracotta)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("All People")
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)
                    Text("\(namesViewModel.allPeople().count) people")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppColors.cardBackground)
                    .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 4)
                    .shadow(color: Color.black.opacity(0.02), radius: 2, x: 0, y: 1)
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    // MARK: - Groups Section

    private var groupsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Section header with sort
            HStack {
                SectionLabel(text: "Groups")
                Spacer()
                Picker("Sort", selection: $groupSortOrder) {
                    ForEach(GroupSortOrder.allCases, id: \.self) { order in
                        Text(order.rawValue).tag(order)
                    }
                }
                .pickerStyle(.menu)
                .tint(AppColors.terracotta)
            }

            if sortedGroups.isEmpty {
                WarmCard {
                    HStack {
                        Spacer()
                        VStack(spacing: AppSpacing.sm) {
                            Image(systemName: "folder")
                                .font(.system(size: 28, weight: .light))
                                .foregroundColor(AppColors.textTertiary.opacity(0.5))
                            Text("No groups yet")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(.vertical, AppSpacing.xl)
                        Spacer()
                    }
                }
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(sortedGroups) { group in
                        groupRow(group)
                    }
                }
            }
        }
    }

    private func groupRow(_ group: Group) -> some View {
        let groupColor = AppColors.groupColor(for: group.color)
        let count = namesViewModel.people(in: group.id).count

        return NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: group)) {
            HStack(spacing: AppSpacing.md) {
                // Color indicator bar
                RoundedRectangle(cornerRadius: 3)
                    .fill(groupColor)
                    .frame(width: 4, height: 40)

                VStack(alignment: .leading, spacing: 3) {
                    Text(group.name)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)
                    Text("\(count) \(count == 1 ? "person" : "people")")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                }

                Spacer()

                // Mini avatars of first few people
                let people = Array(namesViewModel.people(in: group.id).prefix(3))
                HStack(spacing: -8) {
                    ForEach(people) { person in
                        PersonAvatar(person: person, size: 28)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(AppColors.cardBackground, lineWidth: 2)
                            )
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(AppColors.cardBackground)
                    .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 3)
            )
        }
        .buttonStyle(WarmButtonStyle())
        .contextMenu {
            Button(role: .destructive) {
                groupsViewModel.deleteGroup(group)
            } label: {
                Label("Delete Group", systemImage: "trash")
            }
        }
    }
}

// MARK: - Add Group View

struct AddGroupView: View {
    @ObservedObject var groupsViewModel: GroupsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var groupName = ""
    @State private var selectedColor = "blue"

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Name
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Group Name")
                                TextField("Enter group name", text: $groupName)
                                    .font(AppTypography.title2)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }

                        // Color
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "Color")
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 20) {
                                    ForEach(AppGroupColors.all, id: \.0) { colorItem in
                                        Circle()
                                            .fill(colorItem.1)
                                            .frame(width: 44, height: 44)
                                            .overlay(
                                                Circle()
                                                    .stroke(selectedColor == colorItem.0 ? AppColors.textPrimary : Color.clear, lineWidth: 2.5)
                                                    .padding(2)
                                            )
                                            .overlay(
                                                selectedColor == colorItem.0 ?
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundColor(.white) : nil
                                            )
                                            .onTapGesture {
                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                    selectedColor = colorItem.0
                                                }
                                            }
                                            .scaleEffect(selectedColor == colorItem.0 ? 1.1 : 1.0)
                                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedColor)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                }
            }
            .navigationTitle("New Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        groupsViewModel.addGroup(name: groupName, color: selectedColor)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.terracotta)
                    .disabled(groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Edit Group View

struct EditGroupView: View {
    @ObservedObject var groupsViewModel: GroupsViewModel
    @ObservedObject var namesViewModel: NamesViewModel
    let group: Group
    @Environment(\.dismiss) var dismiss
    @State private var groupName: String
    @State private var selectedColor: String
    @State private var pinnedNote: String
    @State private var mergeTargetId: UUID?
    @State private var showingMergeConfirmation = false

    private var otherGroups: [Group] {
        groupsViewModel.groups.filter { $0.id != group.id }
    }

    private var peopleCount: Int {
        namesViewModel.people(in: group.id).count
    }

    init(groupsViewModel: GroupsViewModel, namesViewModel: NamesViewModel, group: Group) {
        self.groupsViewModel = groupsViewModel
        self.namesViewModel = namesViewModel
        self.group = group
        _groupName = State(initialValue: group.name)
        _selectedColor = State(initialValue: group.color)
        _pinnedNote = State(initialValue: group.pinnedNote ?? "")
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Name
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Group Name")
                                TextField("Enter group name", text: $groupName)
                                    .font(AppTypography.title2)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }

                        // Color
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "Color")
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 20) {
                                    ForEach(AppGroupColors.all, id: \.0) { colorItem in
                                        Circle()
                                            .fill(colorItem.1)
                                            .frame(width: 44, height: 44)
                                            .overlay(
                                                Circle()
                                                    .stroke(selectedColor == colorItem.0 ? AppColors.textPrimary : Color.clear, lineWidth: 2.5)
                                                    .padding(2)
                                            )
                                            .overlay(
                                                selectedColor == colorItem.0 ?
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundColor(.white) : nil
                                            )
                                            .onTapGesture {
                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                    selectedColor = colorItem.0
                                                }
                                            }
                                            .scaleEffect(selectedColor == colorItem.0 ? 1.1 : 1.0)
                                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedColor)
                                    }
                                }
                            }
                        }

                        // Pinned Note
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Pinned Note")
                                TextEditor(text: $pinnedNote)
                                    .font(AppTypography.body)
                                    .frame(minHeight: 100)
                                    .scrollContentBackground(.hidden)
                                    .padding(AppSpacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.warmCream)
                                    )
                                Text("Appears at the top of this group's people list")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Merge
                        if !otherGroups.isEmpty {
                            WarmCard {
                                VStack(alignment: .leading, spacing: AppSpacing.md) {
                                    SectionLabel(text: "Merge Groups", color: AppColors.error)

                                    Picker("Merge into", selection: $mergeTargetId) {
                                        Text("Select a group...").tag(nil as UUID?)
                                        ForEach(otherGroups) { targetGroup in
                                            HStack {
                                                Circle()
                                                    .fill(AppColors.groupColor(for: targetGroup.color))
                                                    .frame(width: 10, height: 10)
                                                Text(targetGroup.name)
                                            }
                                            .tag(targetGroup.id as UUID?)
                                        }
                                    }
                                    .tint(AppColors.terracotta)

                                    if mergeTargetId != nil {
                                        Button(role: .destructive) {
                                            showingMergeConfirmation = true
                                        } label: {
                                            HStack {
                                                Image(systemName: "arrow.triangle.merge")
                                                Text("Merge & Delete This Group")
                                            }
                                            .font(AppTypography.callout)
                                            .foregroundColor(AppColors.error)
                                        }
                                    }

                                    Text("Move all \(peopleCount) people from \"\(group.name)\" into another group, then delete this group.")
                                        .font(AppTypography.caption2)
                                        .foregroundColor(AppColors.textTertiary)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                }
            }
            .navigationTitle("Edit Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmedNote = pinnedNote.trimmingCharacters(in: .whitespacesAndNewlines)
                        groupsViewModel.updateGroup(group, name: groupName, color: selectedColor, pinnedNote: trimmedNote.isEmpty ? nil : trimmedNote)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.terracotta)
                    .disabled(groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Merge Groups?", isPresented: $showingMergeConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Merge & Delete", role: .destructive) {
                    mergeGroups()
                }
            } message: {
                if let targetId = mergeTargetId,
                   let targetGroup = groupsViewModel.getGroup(by: targetId) {
                    Text("This will move \(peopleCount) people from \"\(group.name)\" to \"\(targetGroup.name)\" and delete \"\(group.name)\". This cannot be undone.")
                }
            }
        }
    }

    private func mergeGroups() {
        guard let targetId = mergeTargetId else { return }
        namesViewModel.movePeople(fromGroupId: group.id, toGroupId: targetId)
        groupsViewModel.deleteGroup(group)
        dismiss()
    }
}
