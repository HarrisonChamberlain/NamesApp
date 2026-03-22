//
//  PeopleListView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI
import UIKit

struct PeopleListView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group?

    @State private var newName: String = ""
    @State private var showingAddPerson = false
    @State private var showingVoiceCaptureSheet = false
    @State private var showingManualPersonEntry = false
    @State private var showingAddGroup = false
    @State private var showingEditGroup = false
    @State private var searchText: String = ""

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            VStack(spacing: 0) {
                searchBarView
                listView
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
        .navigationTitle(group?.name ?? "All People")
        .toolbar { toolbarContent }
        .sheet(isPresented: $showingVoiceCaptureSheet) {
            VoiceCaptureSheet(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)
        }
        .sheet(isPresented: $showingManualPersonEntry) {
            ManualPersonEntryView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)
        }
        .sheet(isPresented: $showingAddGroup) {
            AddGroupView(groupsViewModel: groupsViewModel)
        }
        .sheet(isPresented: $showingEditGroup) {
            if let currentGroup = group {
                EditGroupView(groupsViewModel: groupsViewModel, namesViewModel: viewModel, group: currentGroup)
            }
        }
    }

    // MARK: - Computed Properties

    private var filteredPeople: [Person] {
        let basePeople = getBasePeople()
        return filterAndSort(people: basePeople)
    }

    private func getBasePeople() -> [Person] {
        if let group = group {
            return viewModel.people(in: group.id)
        } else {
            return viewModel.allPeople()
        }
    }

    private func filterAndSort(people: [Person]) -> [Person] {
        let filtered: [Person]

        if searchText.isEmpty {
            filtered = people
        } else {
            let searchResults = viewModel.searchPeople(query: searchText)
            if let group = group {
                filtered = searchResults.filter { $0.groupId == group.id }
            } else {
                filtered = searchResults
            }
        }

        return filtered.sorted { person1, person2 in
            if person1.isFavorite != person2.isFavorite {
                return person1.isFavorite
            }
            return person1.name < person2.name
        }
    }

    // MARK: - Views

    private var searchBarView: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.textTertiary)
            TextField("Search names, notes, or places...", text: $searchText)
                .font(AppTypography.body)
                .textFieldStyle(PlainTextFieldStyle())
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
        .padding(.horizontal, AppSpacing.xl)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xs)
    }

    @ViewBuilder
    private var listView: some View {
        if filteredPeople.isEmpty {
            Spacer()
            WarmEmptyState(
                icon: "person.3",
                title: "No people yet",
                subtitle: "Tap + or use the microphone to add someone"
            )
            Spacer()
        } else {
            ScrollView {
                VStack(spacing: 0) {
                    // Pinned note
                    if let groupId = group?.id,
                       let currentGroup = groupsViewModel.getGroup(by: groupId),
                       let pinnedNote = currentGroup.pinnedNote,
                       !pinnedNote.isEmpty {
                        pinnedNoteView(note: pinnedNote, group: currentGroup)
                            .padding(.horizontal, AppSpacing.xl)
                            .padding(.top, AppSpacing.md)
                    }

                    // People cards
                    LazyVStack(spacing: AppSpacing.sm) {
                        ForEach(filteredPeople) { person in
                            personRowView(person: person)
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.md)
                    .padding(.bottom, 100) // FAB spacing
                }
            }
        }
    }

    private func pinnedNoteView(note: String, group: Group) -> some View {
        let groupColor = AppColors.groupColor(for: group.color)
        return HStack(alignment: .top, spacing: AppSpacing.md) {
            RoundedRectangle(cornerRadius: 2)
                .fill(groupColor)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundColor(groupColor)
                    Text("Pinned Note")
                        .font(AppTypography.caption)
                        .foregroundColor(groupColor)
                }
                Text(makeAttributedString(from: note))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .environment(\.openURL, OpenURLAction { url in
                        UIApplication.shared.open(url)
                        return .handled
                    })
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(groupColor.opacity(0.06))
        )
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !filteredPeople.filter({ $0.photoFileName != nil }).isEmpty {
            ToolbarItem(placement: .navigationBarLeading) {
                NavigationLink(destination: FlashcardView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)) {
                    Image(systemName: "rectangle.on.rectangle.angled")
                        .foregroundColor(AppColors.terracotta)
                }
            }
        }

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
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.terracotta)
            }
        }

        if let currentGroup = group {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingEditGroup = true }) {
                    Image(systemName: "pencil")
                        .foregroundColor(AppColors.terracotta)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: OCRScanView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: currentGroup)) {
                    Image(systemName: "doc.text.viewfinder")
                        .foregroundColor(AppColors.terracotta)
                }
            }
        }
    }

    // MARK: - Person Row

    private func personRowView(person: Person) -> some View {
        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
            HStack(spacing: AppSpacing.md) {
                PersonAvatar(person: person, size: 52)

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    // Name + favorite
                    HStack(spacing: 6) {
                        Text(person.name)
                            .font(AppTypography.headline)
                            .foregroundColor(AppColors.textPrimary)

                        if person.isFavorite {
                            Image(systemName: "star.fill")
                                .font(.system(size: 10))
                                .foregroundColor(AppColors.favoriteGold)
                        }
                    }

                    // Group badge
                    if let groupId = person.groupId,
                       let personGroup = groupsViewModel.getGroup(by: groupId) {
                        GroupBadge(group: personGroup, compact: true)
                    }

                    // Meta info row
                    HStack(spacing: AppSpacing.md) {
                        if !person.whereMet.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "mappin")
                                    .font(.system(size: 9, weight: .medium))
                                Text(person.whereMet)
                                    .font(AppTypography.caption2)
                            }
                            .foregroundColor(AppColors.textTertiary)
                        }

                        if let lastContacted = person.lastContacted {
                            HStack(spacing: 3) {
                                Image(systemName: "clock")
                                    .font(.system(size: 9, weight: .medium))
                                Text(lastContacted, style: .date)
                                    .font(AppTypography.caption2)
                            }
                            .foregroundColor(AppColors.textTertiary)
                        }
                    }

                    // Notes preview
                    if !person.notes.isEmpty {
                        Text(person.notes)
                            .font(AppTypography.caption2)
                            .foregroundColor(AppColors.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(AppColors.textTertiary.opacity(0.5))
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(AppColors.cardBackground)
                    .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
            )
        }
        .buttonStyle(WarmButtonStyle())
        .contextMenu {
            Button {
                viewModel.toggleFavorite(for: person)
            } label: {
                Label(person.isFavorite ? "Unfavorite" : "Favorite", systemImage: person.isFavorite ? "star.slash" : "star.fill")
            }

            Button(role: .destructive) {
                if let photoFileName = person.photoFileName {
                    ImageManager.shared.deleteImage(fileName: photoFileName)
                }
                if let index = viewModel.people.firstIndex(where: { $0.id == person.id }) {
                    viewModel.people.remove(at: index)
                }
                viewModel.savePeople()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    // MARK: - Helpers

    private func makeAttributedString(from text: String) -> AttributedString {
        var attributedString = AttributedString(text)
        let urlPattern = #"(https?://[^\s]+|www\.[^\s]+)"#

        if let regex = try? NSRegularExpression(pattern: urlPattern, options: []) {
            let nsString = text as NSString
            let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: nsString.length))

            for match in matches.reversed() {
                let matchRange = match.range
                if let swiftRange = Range(matchRange, in: text) {
                    let matchedString = String(text[swiftRange])
                    var urlString = matchedString
                    if urlString.hasPrefix("www.") {
                        urlString = "https://" + urlString
                    }
                    if let url = URL(string: urlString) {
                        if let attributedRange = Range(swiftRange, in: attributedString) {
                            attributedString[attributedRange].link = url
                            attributedString[attributedRange].foregroundColor = .init(AppColors.terracotta)
                            attributedString[attributedRange].underlineStyle = .single
                        }
                    }
                }
            }
        }
        return attributedString
    }
}
