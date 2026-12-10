//
//  RemindersView.swift
//  Names App
//
//  Dedicated reminders tab — follow-ups, overdue items,
//  and people you haven't contacted in a while.
//

import SwiftUI

struct RemindersView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Header
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Reminders")
                                .font(AppTypography.largeTitle)
                                .foregroundColor(AppColors.textPrimary)

                            let overdueCount = viewModel.overdueFollowUps().count
                            let totalReminders = viewModel.peopleWithUpcomingFollowUps().count
                            Text("\(totalReminders) reminder\(totalReminders == 1 ? "" : "s"), \(overdueCount) overdue")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, AppSpacing.sm)

                        // Overdue section
                        overdueSection
                            .padding(.horizontal, AppSpacing.xl)

                        // Upcoming section
                        upcomingSection
                            .padding(.horizontal, AppSpacing.xl)

                        // Don't forget section
                        dontForgetSection
                            .padding(.horizontal, AppSpacing.xl)

                        // Never contacted
                        neverContactedSection
                            .padding(.horizontal, AppSpacing.xl)

                        Spacer().frame(height: 40)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Overdue

    @ViewBuilder
    private var overdueSection: some View {
        let overdue = viewModel.overdueFollowUps()

        if !overdue.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Overdue", color: AppColors.error)
                    Spacer()
                    Text("\(overdue.count)")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.error)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(AppColors.error.opacity(0.1))
                        )
                }

                VStack(spacing: AppSpacing.sm) {
                    ForEach(overdue) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            reminderRow(person: person, isOverdue: true)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - Upcoming

    @ViewBuilder
    private var upcomingSection: some View {
        let upcoming = viewModel.peopleWithUpcomingFollowUps()
            .filter { ($0.followUpDate ?? .distantFuture) > Date() }

        if !upcoming.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Upcoming Follow-ups")

                VStack(spacing: AppSpacing.sm) {
                    ForEach(upcoming) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            reminderRow(person: person, isOverdue: false)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - Don't Forget (30+ days)

    @ViewBuilder
    private var dontForgetSection: some View {
        let stale = viewModel.peopleNotContactedRecently(days: 30)
            .filter { $0.followUpDate == nil } // Exclude those already with reminders
            .sorted { ($0.lastContacted ?? .distantPast) < ($1.lastContacted ?? .distantPast) }

        if !stale.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Haven't Reached Out (30+ Days)")
                    Spacer()
                    Text("\(stale.count)")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                }

                VStack(spacing: AppSpacing.sm) {
                    ForEach(Array(stale.prefix(15))) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            staleRow(person: person)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }

                    if stale.count > 15 {
                        Text("+ \(stale.count - 15) more")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, AppSpacing.sm)
                    }
                }
            }
        }
    }

    // MARK: - Never Contacted

    @ViewBuilder
    private var neverContactedSection: some View {
        let never = viewModel.allPeople()
            .filter { $0.lastContacted == nil && $0.followUpDate == nil }
            .sorted { $0.dateAdded > $1.dateAdded }

        if !never.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Never Followed Up")
                    Spacer()
                    Text("\(never.count)")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                }

                VStack(spacing: AppSpacing.sm) {
                    ForEach(Array(never.prefix(10))) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            staleRow(person: person)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }

                    if never.count > 10 {
                        Text("+ \(never.count - 10) more")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, AppSpacing.sm)
                    }
                }
            }
        }
    }

    // MARK: - Empty State

    @ViewBuilder
    private var emptyState: some View {
        if viewModel.overdueFollowUps().isEmpty &&
           viewModel.peopleWithUpcomingFollowUps().isEmpty &&
           viewModel.peopleNotContactedRecently(days: 30).isEmpty {
            Spacer()
            WarmEmptyState(
                icon: "bell.slash",
                title: "All caught up",
                subtitle: "No reminders or follow-ups right now. Set reminders on individual people to track them here."
            )
            Spacer()
        }
    }

    // MARK: - Row Views

    private func reminderRow(person: Person, isOverdue: Bool) -> some View {
        HStack(spacing: AppSpacing.md) {
            PersonAvatar(person: person, size: 44)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(spacing: 6) {
                    Text(person.name)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)

                    if person.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9))
                            .foregroundColor(AppColors.favoriteGold)
                    }
                }

                if let date = person.followUpDate {
                    HStack(spacing: 4) {
                        Image(systemName: isOverdue ? "exclamationmark.triangle.fill" : "bell")
                            .font(.system(size: 10, weight: .medium))
                        Text(isOverdue ? "Overdue since" : "Follow up")
                            .font(AppTypography.caption2)
                        Text(date, style: .date)
                            .font(AppTypography.caption2)
                    }
                    .foregroundColor(isOverdue ? AppColors.error : AppColors.amber)
                }

                // Show category badges
                let categories = person.categoryIds.compactMap { groupsViewModel.getGroup(by: $0) }
                if !categories.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(Array(categories.prefix(2))) { cat in
                            GroupBadge(group: cat, compact: true)
                        }
                    }
                } else if let groupId = person.groupId,
                          let group = groupsViewModel.getGroup(by: groupId) {
                    GroupBadge(group: group, compact: true)
                }

                // Notes preview
                if !person.notes.isEmpty {
                    Text(person.notes)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                        .lineLimit(2)
                }
            }

            Spacer()

            // Quick action: mark as contacted
            Button(action: {
                viewModel.updateLastContacted(for: person)
                viewModel.updateFollowUp(for: person, date: nil)
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            }) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 24))
                    .foregroundColor(AppColors.sage)
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isOverdue ? AppColors.error.opacity(0.2) : Color.clear, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }

    private func staleRow(person: Person) -> some View {
        HStack(spacing: AppSpacing.md) {
            PersonAvatar(person: person, size: 40)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(person.name)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)

                HStack(spacing: AppSpacing.md) {
                    let categories = person.categoryIds.compactMap { groupsViewModel.getGroup(by: $0) }
                    if let firstCat = categories.first {
                        GroupBadge(group: firstCat, compact: true)
                    } else if let groupId = person.groupId,
                              let group = groupsViewModel.getGroup(by: groupId) {
                        GroupBadge(group: group, compact: true)
                    }

                    if let last = person.lastContacted {
                        HStack(spacing: 3) {
                            Image(systemName: "clock")
                                .font(.system(size: 9, weight: .medium))
                            Text(last, style: .date)
                                .font(AppTypography.caption2)
                        }
                        .foregroundColor(AppColors.textTertiary)
                    } else {
                        Text("Never contacted")
                            .font(AppTypography.caption2)
                            .foregroundColor(AppColors.error.opacity(0.7))
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(AppColors.textTertiary.opacity(0.5))
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        )
    }
}
