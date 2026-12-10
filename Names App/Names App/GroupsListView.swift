//
//  GroupsListView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI
import CloudKit

struct GroupsListView: View {
    @ObservedObject var groupsViewModel: GroupsViewModel
    @ObservedObject var namesViewModel: NamesViewModel
    @State private var showingAddGroup = false
    @State private var showingQuickAddSheet = false
    @State private var showingManualPersonEntry = false
    @State private var showingSettings = false
    @State private var showingImportContacts = false
    @State private var searchText: String = ""
    @StateObject private var calendarManager = CalendarManager.shared
    
    private var filteredGroups: [Group] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let baseGroups = groupsViewModel.groups
        
        let matchingGroups: [Group]
        if query.isEmpty {
            matchingGroups = baseGroups
        } else {
            matchingGroups = baseGroups.filter { group in
                group.name.lowercased().contains(query)
            }
        }
        
        return matchingGroups.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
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

                        quickNavButtons
                            .padding(.horizontal, AppSpacing.xl)

                        searchBarView
                            .padding(.horizontal, AppSpacing.xl)

                        allPeopleSection
                            .padding(.horizontal, AppSpacing.xl)

                        // Bottom spacing for FAB
                        Spacer().frame(height: 80)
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
                        .padding(.trailing, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.xl)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if calendarManager.authorized {
                    calendarManager.fetchUpcomingEvents(people: namesViewModel.people)
                }
            }
            .sheet(isPresented: $showingAddGroup) {
                AddGroupView(groupsViewModel: groupsViewModel)
            }
            .sheet(isPresented: $showingQuickAddSheet) {
                QuickAddPersonSheet(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)
            }
            .sheet(isPresented: $showingManualPersonEntry) {
                ManualPersonEntryView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)
            }
            .sheet(isPresented: $showingImportContacts) {
                ImportContactsView(viewModel: namesViewModel, groupsViewModel: groupsViewModel)
            }
        }
    }

    // MARK: - Hero Header

    private var heroHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Your People")
                    .font(AppTypography.largeTitle)
                    .foregroundColor(AppColors.textPrimary)

                let activeCount = namesViewModel.activePeople().count
                let totalCount = namesViewModel.allPeople().count
                if activeCount == totalCount {
                    Text("\(totalCount) connection\(totalCount == 1 ? "" : "s") saved")
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textTertiary)
                } else {
                    Text("\(activeCount) active of \(totalCount)")
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textTertiary)
                }
            }

            Spacer()

            HStack(spacing: AppSpacing.sm) {
                Button(action: { showingImportContacts = true }) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(AppColors.terracotta)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(AppColors.terracottaLight)
                        )
                }

                Menu {
                    Button("New Person", systemImage: "person.badge.plus") {
                        showingManualPersonEntry = true
                    }
                    Button("Import from Contacts", systemImage: "person.crop.circle.badge.plus") {
                        showingImportContacts = true
                    }
                    Button("New Category", systemImage: "folder.badge.plus") {
                        showingAddGroup = true
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(AppColors.terracotta)
                        )
                }
            }
        }
        .padding(.horizontal, AppSpacing.xl)
    }
    
    private var quickNavButtons: some View {
        HStack(spacing: AppSpacing.sm) {
            NavigationLink(destination: NetworkMapView(viewModel: namesViewModel, groupsViewModel: groupsViewModel)) {
                compactTopButton(title: "Network", icon: "point.3.connected.trianglepath.dotted", color: AppColors.dustyBlue)
            }
            .buttonStyle(WarmButtonStyle())
            
            NavigationLink(destination: TimelineView(viewModel: namesViewModel, groupsViewModel: groupsViewModel)) {
                compactTopButton(title: "Timeline", icon: "clock.arrow.circlepath", color: AppColors.amber)
            }
            .buttonStyle(WarmButtonStyle())
            
            NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)) {
                compactTopButton(title: "All People", icon: "person.3.fill", color: AppColors.terracotta)
            }
            .buttonStyle(WarmButtonStyle())
            
            NavigationLink(destination: FlashcardView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)) {
                compactTopButton(title: "Study", icon: "rectangle.on.rectangle.angled", color: AppColors.sage)
            }
            .buttonStyle(WarmButtonStyle())
        }
    }
    
    private func compactTopButton(title: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(color)
            Text(title)
                .font(AppTypography.caption2)
                .foregroundColor(AppColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
        )
    }
    
    private var searchBarView: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            TextField("", text: $searchText, prompt: Text("Search categories...").foregroundColor(AppColors.textTertiary))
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
    }
    
    @ViewBuilder
    private var allPeopleSection: some View {
        if filteredGroups.isEmpty {
            WarmCard {
                HStack {
                    Spacer()
                    VStack(spacing: AppSpacing.sm) {
                        Image(systemName: "person.3")
                            .font(.system(size: 26, weight: .light))
                            .foregroundColor(AppColors.textTertiary.opacity(0.5))
                        Text(searchText.isEmpty ? "No categories yet" : "No categories found")
                            .font(AppTypography.callout)
                            .foregroundColor(AppColors.textTertiary)
                    }
                    .padding(.vertical, AppSpacing.xl)
                    Spacer()
                }
            }
        } else {
            VStack(spacing: AppSpacing.sm) {
                ForEach(filteredGroups) { group in
                    NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: group)) {
                        categoryRow(group)
                    }
                    .buttonStyle(WarmButtonStyle())
                }
            }
        }
    }
    
    private func categoryRow(_ group: Group) -> some View {
        let count = namesViewModel.people(in: group.id).count
        let groupColor = AppColors.groupColor(for: group.color)
        
        return HStack(spacing: AppSpacing.md) {
            Circle()
                .fill(groupColor)
                .frame(width: 12, height: 12)
            
            VStack(alignment: .leading, spacing: 3) {
                Text(group.name)
                    .font(AppTypography.headline)
                    .foregroundColor(AppColors.textPrimary)
                
                Text("\(count) \(count == 1 ? "person" : "people")")
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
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
    
    private func personRow(_ person: Person) -> some View {
        HStack(spacing: AppSpacing.md) {
            PersonAvatar(person: person, size: 44)
            
            VStack(alignment: .leading, spacing: 3) {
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
                
                if !person.notes.isEmpty {
                    Text(person.notes)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                        .lineLimit(1)
                } else if !person.whereMet.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "mappin")
                            .font(.system(size: 9, weight: .medium))
                        Text(person.whereMet)
                            .font(AppTypography.caption2)
                    }
                    .foregroundColor(AppColors.textTertiary)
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

    // MARK: - Invest This Week

    @ViewBuilder
    private var investThisWeekSection: some View {
        let queue = namesViewModel.weeklyQueue(limit: 5)

        if !queue.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Invest This Week", color: AppColors.terracotta)

                VStack(spacing: AppSpacing.sm) {
                    ForEach(queue) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, person: person)) {
                            investRow(person: person)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }
                }
            }
        }
    }

    private func investRow(person: Person) -> some View {
        HStack(spacing: AppSpacing.md) {
            PersonAvatar(person: person, size: 44)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(spacing: 6) {
                    Text(person.name)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)

                    Image(systemName: person.relationshipTier.icon)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(AppColors.terracotta.opacity(0.6))
                }

                if !person.whyTheyMatter.isEmpty {
                    Text(person.whyTheyMatter)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                        .italic()
                }

                // Category badges
                let categories = person.categoryIds.compactMap { groupsViewModel.getGroup(by: $0) }
                if !categories.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(Array(categories.prefix(3))) { group in
                            GroupBadge(group: group, compact: true)
                        }
                    }
                }

                // Open actions count
                let openCount = namesViewModel.openActions(for: person.id).count
                if openCount > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "tray.full")
                            .font(.system(size: 9, weight: .medium))
                        Text("\(openCount) open action\(openCount == 1 ? "" : "s")")
                            .font(AppTypography.caption2)
                    }
                    .foregroundColor(AppColors.amber)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(AppColors.textTertiary)
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppColors.terracotta.opacity(0.1), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }

    // MARK: - Thank-You Notes

    @ViewBuilder
    private var thankYouSection: some View {
        let openThankYous = namesViewModel.openThankYouActions()

        if !openThankYous.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Thank-You Notes", color: AppColors.sage)
                    Spacer()
                    Text("\(openThankYous.count) to write")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.sage)
                }

                VStack(spacing: AppSpacing.sm) {
                    ForEach(Array(openThankYous.prefix(3))) { action in
                        if let person = namesViewModel.people.first(where: { $0.id == action.personId }) {
                            NavigationLink(destination: PersonDetailView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, person: person)) {
                                thankYouRow(action: action, person: person)
                            }
                            .buttonStyle(WarmButtonStyle())
                        }
                    }
                }
            }
        }
    }

    private func thankYouRow(action: RelationshipAction, person: Person) -> some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: "heart.text.square")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(AppColors.sage)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(person.name)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                if !action.reason.isEmpty {
                    Text(action.reason)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(action.status.label)
                .font(AppTypography.caption2)
                .foregroundColor(AppColors.sage)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(AppColors.sageLight)
                )
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.sage.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppColors.sage.opacity(0.12), lineWidth: 1)
                )
        )
    }

    // MARK: - Follow-ups Section

    @ViewBuilder
    private var followUpsSection: some View {
        let overdue = namesViewModel.overdueFollowUps()
        let upcoming = Array(namesViewModel.peopleWithUpcomingFollowUps().filter { ($0.followUpDate ?? .distantFuture) > Date() }.prefix(3))
        let allFollowUps = overdue + upcoming

        if !allFollowUps.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Follow-ups", color: AppColors.amber)
                    Spacer()
                    if !overdue.isEmpty {
                        Text("\(overdue.count) overdue")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.error)
                    }
                }

                VStack(spacing: AppSpacing.sm) {
                    ForEach(Array(allFollowUps.prefix(5))) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, person: person)) {
                            followUpRow(person: person)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }
                }
            }
        }
    }

    private func followUpRow(person: Person) -> some View {
        let isOverdue = (person.followUpDate ?? .distantFuture) <= Date()

        return HStack(spacing: AppSpacing.md) {
            Image(systemName: isOverdue ? "bell.badge.fill" : "bell")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isOverdue ? AppColors.error : AppColors.amber)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(person.name)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                if let date = person.followUpDate {
                    Text(isOverdue ? "Overdue since \(date, style: .date)" : "Follow up \(date, style: .date)")
                        .font(AppTypography.caption2)
                        .foregroundColor(isOverdue ? AppColors.error : AppColors.textTertiary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(AppColors.textTertiary)
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isOverdue ? AppColors.error.opacity(0.06) : AppColors.amber.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isOverdue ? AppColors.error.opacity(0.15) : AppColors.amber.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - All People Card

    private var allPeopleCard: some View {
        NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)) {
            VStack(spacing: AppSpacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.terracotta.opacity(0.15), AppColors.terracotta.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.terracotta)
                }

                Text("All People")
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text("\(namesViewModel.allPeople().count)")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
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

    // MARK: - Study Names Card

    private var studyNamesCard: some View {
        NavigationLink(destination: FlashcardView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)) {
            VStack(spacing: AppSpacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.sage.opacity(0.15), AppColors.sage.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                    Image(systemName: "rectangle.on.rectangle.angled")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.sage)
                }

                Text("Study")
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text("Names")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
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

    // MARK: - Calendar Section

    @ViewBuilder
    private var calendarSection: some View {
        if calendarManager.authorized {
            let eventsWithPeople = calendarManager.upcomingEvents.filter { !$0.matchedPersonIds.isEmpty }
            let eventsToday = calendarManager.upcomingEvents.filter {
                Calendar.current.isDateInToday($0.startDate)
            }
            let relevantEvents = !eventsWithPeople.isEmpty ? eventsWithPeople : eventsToday

            if !relevantEvents.isEmpty {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack {
                        SectionLabel(text: "Upcoming", color: AppColors.dustyBlue)
                        Spacer()
                        Image(systemName: "calendar")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(AppColors.dustyBlue)
                    }

                    VStack(spacing: AppSpacing.sm) {
                        ForEach(Array(relevantEvents.prefix(4))) { event in
                            calendarEventRow(event)
                        }
                    }
                }
            }
        } else {
            // Prompt to connect calendar
            Button(action: {
                Task {
                    let granted = await calendarManager.requestAccess()
                    if granted {
                        calendarManager.fetchUpcomingEvents(people: namesViewModel.people)
                    }
                }
            }) {
                HStack(spacing: AppSpacing.md) {
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(AppColors.dustyBlue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Connect Calendar")
                            .font(AppTypography.callout)
                            .foregroundColor(AppColors.textPrimary)
                        Text("See upcoming events with your people")
                            .font(AppTypography.caption2)
                            .foregroundColor(AppColors.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(AppColors.textTertiary)
                }
                .padding(AppSpacing.lg)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppColors.dustyBlue.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(AppColors.dustyBlue.opacity(0.12), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(WarmButtonStyle())
        }
    }

    private func calendarEventRow(_ event: CalendarManager.MatchedEvent) -> some View {
        let matchedPeople = event.matchedPersonIds.compactMap { pid in
            namesViewModel.people.first { $0.id == pid }
        }

        return HStack(spacing: AppSpacing.md) {
            // Time
            VStack(spacing: 1) {
                Text(event.startDate, format: .dateTime.hour().minute())
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.dustyBlue)
                if !Calendar.current.isDateInToday(event.startDate) {
                    Text(event.startDate, format: .dateTime.weekday(.abbreviated))
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                }
            }
            .frame(width: 50)

            // Color bar
            RoundedRectangle(cornerRadius: 2)
                .fill(AppColors.dustyBlue)
                .frame(width: 3, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(1)

                if !matchedPeople.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 9, weight: .medium))
                        Text(matchedPeople.map(\.name).joined(separator: ", "))
                            .font(AppTypography.caption2)
                            .lineLimit(1)
                    }
                    .foregroundColor(AppColors.terracotta)
                } else if let location = event.location, !location.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "mappin")
                            .font(.system(size: 9, weight: .medium))
                        Text(location)
                            .font(AppTypography.caption2)
                            .lineLimit(1)
                    }
                    .foregroundColor(AppColors.textTertiary)
                }
            }

            Spacer()
        }
        .padding(AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.02), radius: 3, x: 0, y: 1)
        )
    }

    // MARK: - Don't Forget Section

    @ViewBuilder
    private var dontForgetSection: some View {
        let stale = namesViewModel.peopleNotContactedRecently(days: 30)
            .filter { $0.relationshipTier != .remember } // Only show people you're actively investing in
            .sorted { $0.lastContacted ?? .distantPast < $1.lastContacted ?? .distantPast }

        if !stale.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Don't Forget")
                    Spacer()
                    Text("\(stale.count) people")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.md) {
                        ForEach(Array(stale.prefix(10))) { person in
                            NavigationLink(destination: PersonDetailView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, person: person)) {
                                VStack(spacing: AppSpacing.sm) {
                                    PersonAvatar(person: person, size: 48)

                                    Text(person.name.components(separatedBy: " ").first ?? person.name)
                                        .font(AppTypography.caption)
                                        .foregroundColor(AppColors.textPrimary)
                                        .lineLimit(1)

                                    if let last = person.lastContacted {
                                        Text(last, style: .date)
                                            .font(AppTypography.caption2)
                                            .foregroundColor(AppColors.textTertiary)
                                    } else {
                                        Text("Never")
                                            .font(AppTypography.caption2)
                                            .foregroundColor(AppColors.error)
                                    }
                                }
                                .frame(width: 72)
                            }
                            .buttonStyle(WarmButtonStyle())
                        }
                    }
                }
            }
        }
    }

    // MARK: - Timeline Card

    private var timelineCard: some View {
        NavigationLink(destination: TimelineView(viewModel: namesViewModel, groupsViewModel: groupsViewModel)) {
            VStack(spacing: AppSpacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.amber.opacity(0.15), AppColors.amber.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.amber)
                }

                Text("Timeline")
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text("History")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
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

    // MARK: - Network Map Card

    private var networkMapCard: some View {
        NavigationLink(destination: NetworkMapView(viewModel: namesViewModel, groupsViewModel: groupsViewModel)) {
            VStack(spacing: AppSpacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.dustyBlue.opacity(0.15), AppColors.dustyBlue.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.dustyBlue)
                }

                Text("Network")
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                Text("Map")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
            .frame(maxWidth: .infinity)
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
                                SectionLabel(text: "Category Name")
                                TextField("", text: $groupName, prompt: Text("Enter category name").foregroundColor(AppColors.textTertiary))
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
            .navigationTitle("New Category")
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
    @State private var isSharing = false
    @State private var activeShare: CKShare?
    @State private var shareError: String?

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
                                SectionLabel(text: "Category Name")
                                TextField("", text: $groupName, prompt: Text("Enter category name").foregroundColor(AppColors.textTertiary))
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
                                    .foregroundColor(AppColors.textPrimary)
                                    .frame(minHeight: 100)
                                    .scrollContentBackground(.hidden)
                                    .padding(AppSpacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.inputBackground)
                                    )
                                Text("Appears at the top of this category's people list")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Share via iCloud
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Share Category", color: AppColors.dustyBlue)

                                Button(action: {
                                    Task {
                                        do {
                                            let share = try await CloudKitManager.shared.shareGroup(group)
                                            activeShare = share
                                            isSharing = true
                                        } catch {
                                            shareError = error.localizedDescription
                                        }
                                    }
                                }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "person.badge.plus")
                                            .font(.system(size: 14, weight: .medium))
                                        Text("Share with Someone")
                                            .font(AppTypography.callout)
                                    }
                                    .foregroundColor(AppColors.dustyBlue)
                                    .padding(.horizontal, AppSpacing.lg)
                                    .padding(.vertical, AppSpacing.sm)
                                    .background(
                                        Capsule()
                                            .fill(AppColors.dustyBlue.opacity(0.1))
                                    )
                                }

                                if let error = shareError {
                                    Text(error)
                                        .font(AppTypography.caption2)
                                        .foregroundColor(AppColors.error)
                                }

                                Text("Share this category via iCloud so others can see these people and notes.")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Merge
                        if !otherGroups.isEmpty {
                            WarmCard {
                                VStack(alignment: .leading, spacing: AppSpacing.md) {
                                    SectionLabel(text: "Merge Categories", color: AppColors.error)

                                    Picker("Merge into", selection: $mergeTargetId) {
                                        Text("Select a category...").tag(nil as UUID?)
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
                                                Text("Merge & Delete This Category")
                                            }
                                            .font(AppTypography.callout)
                                            .foregroundColor(AppColors.error)
                                        }
                                    }

                                    Text("Move all \(peopleCount) people from \"\(group.name)\" into another category, then delete this one.")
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
            .navigationTitle("Edit Category")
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
            .alert("Merge Categories?", isPresented: $showingMergeConfirmation) {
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
            .sheet(isPresented: $isSharing) {
                if let share = activeShare {
                    CloudSharingView(
                        share: share,
                        container: CKContainer(identifier: "iCloud.Cloud.com.namesapp.NamesApp"),
                        group: group
                    )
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
