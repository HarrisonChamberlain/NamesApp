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
    @State private var showingQuickAddSheet = false
    @State private var showingVoiceEntrySheet = false
    @State private var showingManualPersonEntry = false
    @State private var showingAddGroup = false
    @State private var showingEditGroup = false
    @State private var searchText: String = ""
    @State private var showingAddOptions = false
    @State private var selectedCategoryTab: CategoryTab = .names

    enum CategoryTab: String, CaseIterable {
        case names = "Names"
        case network = "Network"
        case starred = "Starred"
    }

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            VStack(spacing: 0) {
                if group != nil {
                    groupActionBar
                    categoryTabPicker
                }
                if group == nil || selectedCategoryTab != .network {
                    searchBarView
                }
                if group != nil && selectedCategoryTab == .network {
                    categoryNetworkView
                } else {
                    listView
                }
            }

            // Floating quick-add button
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    FloatingActionButton(icon: "plus") {
                        showingQuickAddSheet = true
                    }
                    .contextMenu {
                        addEntryOptionsMenu
                    }
                    .padding(.trailing, AppSpacing.xl)
                    .padding(.bottom, AppSpacing.xl)
                }
            }
        }
        .navigationTitle(group?.name ?? "All People")
        .sheet(isPresented: $showingQuickAddSheet) {
            QuickAddPersonSheet(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)
        }
        .sheet(isPresented: $showingVoiceEntrySheet) {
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
        .confirmationDialog("Add New", isPresented: $showingAddOptions) {
            Button("New Person") { showingManualPersonEntry = true }
            Button("New Group") { showingAddGroup = true }
            Button("Cancel", role: .cancel) { }
        }
        .fullScreenCover(isPresented: $showingOCRScan) {
            if let currentGroup = group {
                NavigationView {
                    OCRScanView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: currentGroup)
                }
            }
        }
    }

    // MARK: - Computed Properties

    private struct PeopleSection: Identifiable {
        let id: String
        let title: String
        let group: Group?
        let people: [Person]
    }

    private var filteredPeople: [Person] {
        let basePeople = getBasePeople()
        return filterAndSort(people: basePeople)
    }

    private var displayedPeople: [Person] {
        guard group != nil, selectedCategoryTab == .starred else {
            return filteredPeople
        }
        return filteredPeople.filter(\.isFavorite)
    }

    private var groupedPeopleSections: [PeopleSection] {
        guard group == nil else { return [] }

        var groupedPeople: [UUID: [Person]] = [:]
        var uncategorizedPeople: [Person] = []

        for person in filteredPeople {
            if let sectionGroup = primaryCategory(for: person) {
                groupedPeople[sectionGroup.id, default: []].append(person)
            } else {
                uncategorizedPeople.append(person)
            }
        }

        let sortedSections = groupedPeople.keys
            .compactMap { groupId -> PeopleSection? in
                guard let sectionGroup = groupsViewModel.getGroup(by: groupId),
                      let people = groupedPeople[groupId] else { return nil }
                return PeopleSection(
                    id: sectionGroup.id.uuidString,
                    title: sectionGroup.name,
                    group: sectionGroup,
                    people: people
                )
            }
            .sorted { section1, section2 in
                section1.title.localizedCaseInsensitiveCompare(section2.title) == .orderedAscending
            }

        if uncategorizedPeople.isEmpty {
            return sortedSections
        }

        return sortedSections + [
            PeopleSection(
                id: "uncategorized",
                title: "Uncategorized",
                group: nil,
                people: uncategorizedPeople
            )
        ]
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
                filtered = searchResults.filter { $0.categoryIds.contains(group.id) || $0.groupId == group.id }
            } else {
                filtered = searchResults
            }
        }

        return filtered.sorted(by: sortPeople)
    }

    private func sortPeople(_ person1: Person, _ person2: Person) -> Bool {
        if person1.isFavorite != person2.isFavorite {
            return person1.isFavorite
        }
        return person1.name.localizedCaseInsensitiveCompare(person2.name) == .orderedAscending
    }

    private func primaryCategory(for person: Person) -> Group? {
        if let legacyGroup = groupsViewModel.getGroup(by: person.groupId) {
            return legacyGroup
        }

        let categoryGroups = person.categoryIds.compactMap { groupsViewModel.getGroup(by: $0) }
        return categoryGroups.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }.first
    }

    // MARK: - Views

    private var searchBarView: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            TextField("", text: $searchText, prompt: Text("Search names, notes, or places...").foregroundColor(AppColors.textTertiary))
                .font(AppTypography.body)
                .foregroundColor(AppColors.textPrimary)
                .textFieldStyle(PlainTextFieldStyle())
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.inputBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppColors.textTertiary.opacity(0.4), lineWidth: 1)
                )
        )
        .padding(.horizontal, AppSpacing.xl)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xs)
    }

    @ViewBuilder
    private var listView: some View {
        if displayedPeople.isEmpty {
            Spacer()
            WarmEmptyState(
                icon: selectedCategoryTab == .starred ? "star" : "person.3",
                title: selectedCategoryTab == .starred ? "No starred people yet" : "No people yet",
                subtitle: selectedCategoryTab == .starred ? "Favorite someone to build your intentional list" : "Tap + to quickly add someone"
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
                    SwiftUI.Group {
                        if group == nil {
                            LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                                ForEach(groupedPeopleSections) { section in
                                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                        categorySectionHeader(section: section)

                                        LazyVStack(spacing: AppSpacing.sm) {
                                            ForEach(section.people) { person in
                                                personRowView(person: person)
                                            }
                                        }
                                    }
                                }
                            }
                        } else {
                            LazyVStack(spacing: AppSpacing.sm) {
                                ForEach(displayedPeople) { person in
                                    personRowView(person: person)
                                }
                            }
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

    private func categorySectionHeader(section: PeopleSection) -> some View {
        HStack(spacing: AppSpacing.sm) {
            if let sectionGroup = section.group {
                GroupBadge(group: sectionGroup, compact: false)
            } else {
                Text(section.title)
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppColors.textTertiary.opacity(0.12)))
            }

            Text("\(section.people.count)")
                .font(AppTypography.caption2)
                .foregroundColor(AppColors.textTertiary)

            Spacer()
        }
        .padding(.bottom, 2)
    }

    @State private var showingOCRScan = false
    @State private var showingStudyFromMenu = false

    private var groupActionBar: some View {
        HStack(spacing: AppSpacing.md) {
            let canStudy = !displayedPeople.isEmpty

            if canStudy {
                NavigationLink(destination: FlashcardView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)) {
                    HStack(spacing: 5) {
                        Image(systemName: "rectangle.on.rectangle.angled")
                            .font(.system(size: 12, weight: .medium))
                        Text("Study")
                            .font(AppTypography.caption)
                    }
                    .foregroundColor(AppColors.sage)
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(AppColors.sage.opacity(0.1))
                    )
                }
            }

            Button(action: {
                showingEditGroup = true
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .medium))
                    Text("Edit")
                        .font(AppTypography.caption)
                }
                .foregroundColor(AppColors.terracotta)
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(AppColors.terracottaLight)
                )
            }

            Menu {
                if canStudy {
                    Button("Study", systemImage: "rectangle.on.rectangle.angled") {
                        showingStudyFromMenu = true
                    }
                }

                Button("Edit", systemImage: "pencil") {
                    showingEditGroup = true
                }

                Button("Scan", systemImage: "doc.text.viewfinder") {
                    showingOCRScan = true
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(AppColors.textSecondary)
            }

            Spacer()
        }
        .background(
            NavigationLink(
                destination: FlashcardView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group),
                isActive: $showingStudyFromMenu
            ) {
                EmptyView()
            }
            .hidden()
        )
        .padding(.horizontal, AppSpacing.xl)
        .padding(.top, AppSpacing.sm)
    }
    
    private var categoryTabPicker: some View {
        HStack(spacing: 6) {
            ForEach(CategoryTab.allCases, id: \.self) { tab in
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        selectedCategoryTab = tab
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: tabIcon(for: tab))
                            .font(.system(size: 12, weight: .semibold))
                        Text(tab.rawValue)
                            .font(AppTypography.callout.weight(.semibold))
                    }
                        .foregroundColor(tabTextColor(for: tab))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(tabBackgroundColor(for: tab))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.textPrimary.opacity(0.9))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.22), lineWidth: 1)
                )
        )
        .padding(.horizontal, AppSpacing.xl)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xs)
    }

    private func tabIcon(for tab: CategoryTab) -> String {
        switch tab {
        case .names:
            return "person.2.fill"
        case .network:
            return "point.3.connected.trianglepath.dotted"
        case .starred:
            return "star.fill"
        }
    }

    private func tabTextColor(for tab: CategoryTab) -> Color {
        tab == selectedCategoryTab ? AppColors.textPrimary : Color.white.opacity(0.9)
    }

    private func tabBackgroundColor(for tab: CategoryTab) -> Color {
        tab == selectedCategoryTab ? Color.white : Color.clear
    }
    
    @ViewBuilder
    private var categoryNetworkView: some View {
        if let currentGroup = group {
            NetworkMapView(
                viewModel: viewModel,
                groupsViewModel: groupsViewModel,
                focusedGroup: currentGroup
            )
        }
    }

    @ViewBuilder
    private var addEntryOptionsMenu: some View {
        Button("Quick Add", systemImage: "bolt.fill") {
            showingQuickAddSheet = true
        }

        Button("Voice Entry", systemImage: "mic.fill") {
            showingVoiceEntrySheet = true
        }

        Button("Manual Add", systemImage: "square.and.pencil") {
            showingManualPersonEntry = true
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

                    // Tier + Closeness badges
                    HStack(spacing: 6) {
                        // Investment tier
                        if person.relationshipTier != .remember {
                            HStack(spacing: 3) {
                                Image(systemName: person.relationshipTier.icon)
                                    .font(.system(size: 8, weight: .medium))
                                Text(person.relationshipTier.label)
                                    .font(AppTypography.caption2)
                            }
                            .foregroundColor(AppColors.terracotta)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.terracotta.opacity(0.1)))
                        }

                        // Closeness
                        if let closeness = person.closeness {
                            HStack(spacing: 3) {
                                Image(systemName: closeness.icon)
                                    .font(.system(size: 8, weight: .medium))
                                Text(closeness.label)
                                    .font(AppTypography.caption2)
                            }
                            .foregroundColor(AppColors.sage)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.sage.opacity(0.1)))
                        }
                    }

                    // Category badges
                    let categories = person.categoryIds.compactMap { groupsViewModel.getGroup(by: $0) }
                    if !categories.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(Array(categories.prefix(3))) { cat in
                                GroupBadge(group: cat, compact: true)
                            }
                            if categories.count > 3 {
                                Text("+\(categories.count - 3)")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }
                    } else if let groupId = person.groupId,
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
