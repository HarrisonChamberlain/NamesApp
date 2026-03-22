//
//  FavoritesListView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI

struct FavoritesListView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    @State private var searchText: String = ""

    var favorites: [Person] {
        let baseFavorites = viewModel.favorites()
        if searchText.isEmpty {
            return baseFavorites.sorted { $0.name < $1.name }
        } else {
            return viewModel.searchPeople(query: searchText).filter { $0.isFavorite }
                .sorted { $0.name < $1.name }
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textTertiary)
                        TextField("Search favorites...", text: $searchText)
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

                    if favorites.isEmpty {
                        Spacer()
                        WarmEmptyState(
                            icon: "star",
                            title: "No favorites yet",
                            subtitle: "Mark people as favorites to see them here"
                        )
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: AppSpacing.sm) {
                                ForEach(favorites) { person in
                                    NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                                        favoriteRow(person: person)
                                    }
                                    .buttonStyle(WarmButtonStyle())
                                }
                            }
                            .padding(.horizontal, AppSpacing.xl)
                            .padding(.top, AppSpacing.md)
                            .padding(.bottom, AppSpacing.xxxl)
                        }
                    }
                }
            }
            .navigationTitle("Favorites")
        }
    }

    private func favoriteRow(person: Person) -> some View {
        HStack(spacing: AppSpacing.md) {
            PersonAvatar(person: person, size: 52)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(spacing: 6) {
                    Text(person.name)
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundColor(AppColors.favoriteGold)
                }

                if let groupId = person.groupId,
                   let personGroup = groupsViewModel.getGroup(by: groupId) {
                    GroupBadge(group: personGroup, compact: true)
                }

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
}
