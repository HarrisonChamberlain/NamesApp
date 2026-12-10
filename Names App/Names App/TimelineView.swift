//
//  TimelineView.swift
//  Names App
//
//  Timeline showing when people were added, grouped by time period.
//  Helps you see who you've been meeting and when.
//

import SwiftUI

struct TimelineView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel

    private var groupedPeople: [(String, [Person])] {
        let all = viewModel.allPeople().sorted { $0.dateAdded > $1.dateAdded }
        var groups: [(String, [Person])] = []
        var currentLabel = ""
        var currentBucket: [Person] = []

        for person in all {
            let label = timeLabel(for: person.dateAdded)
            if label != currentLabel {
                if !currentBucket.isEmpty {
                    groups.append((currentLabel, currentBucket))
                }
                currentLabel = label
                currentBucket = [person]
            } else {
                currentBucket.append(person)
            }
        }
        if !currentBucket.isEmpty {
            groups.append((currentLabel, currentBucket))
        }

        return groups
    }

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            if viewModel.allPeople().isEmpty {
                WarmEmptyState(
                    icon: "clock",
                    title: "No history yet",
                    subtitle: "People you add will show up here in a timeline"
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // Header
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Timeline")
                                .font(AppTypography.largeTitle)
                                .foregroundColor(AppColors.textPrimary)

                            Text("\(viewModel.allPeople().count) people added")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, AppSpacing.sm)
                        .padding(.bottom, AppSpacing.xl)

                        // Timeline
                        ForEach(Array(groupedPeople.enumerated()), id: \.offset) { index, group in
                            let (label, people) = group
                            let isLast = index == groupedPeople.count - 1

                            timelineSection(label: label, people: people, isLast: isLast)
                        }

                        Spacer().frame(height: 40)
                    }
                }
            }
        }
        .navigationTitle("Timeline")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Timeline Section

    private func timelineSection(label: String, people: [Person], isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // Left: timeline line + dot
            VStack(spacing: 0) {
                Circle()
                    .fill(AppColors.terracotta)
                    .frame(width: 10, height: 10)
                    .padding(.top, 6)

                if !isLast {
                    Rectangle()
                        .fill(AppColors.terracotta.opacity(0.2))
                        .frame(width: 2)
                }
            }
            .frame(width: 30)

            // Right: content
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                // Period label
                HStack {
                    Text(label)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)

                    Text("\(people.count)")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(AppColors.textTertiary.opacity(0.1))
                        )
                }

                // People in this period
                VStack(spacing: AppSpacing.sm) {
                    ForEach(people) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            timelineRow(person: person)
                        }
                        .buttonStyle(WarmButtonStyle())
                    }
                }
                .padding(.bottom, AppSpacing.xl)
            }
            .padding(.trailing, AppSpacing.xl)
        }
        .padding(.leading, AppSpacing.xl)
    }

    // MARK: - Timeline Row

    private func timelineRow(person: Person) -> some View {
        HStack(spacing: AppSpacing.md) {
            PersonAvatar(person: person, size: 40)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(spacing: 6) {
                    Text(person.name)
                        .font(AppTypography.callout)
                        .fontWeight(.medium)
                        .foregroundColor(AppColors.textPrimary)

                    if person.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9))
                            .foregroundColor(AppColors.favoriteGold)
                    }
                }

                HStack(spacing: AppSpacing.md) {
                    if let groupId = person.groupId,
                       let group = groupsViewModel.getGroup(by: groupId) {
                        GroupBadge(group: group, compact: true)
                    }

                    if !person.whereMet.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "mappin")
                                .font(.system(size: 9, weight: .medium))
                            Text(person.whereMet)
                                .font(AppTypography.caption2)
                        }
                        .foregroundColor(AppColors.textTertiary)
                    }
                }

                // Date added
                Text(person.dateAdded, style: .date)
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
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

    // MARK: - Time Label

    private func timeLabel(for date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()

        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else if let weekAgo = calendar.date(byAdding: .day, value: -7, to: now),
                  date > weekAgo {
            return "This Week"
        } else if let twoWeeksAgo = calendar.date(byAdding: .day, value: -14, to: now),
                  date > twoWeeksAgo {
            return "Last Week"
        } else {
            // Group by month
            let formatter = DateFormatter()
            formatter.dateFormat = "MMMM yyyy"
            return formatter.string(from: date)
        }
    }
}
