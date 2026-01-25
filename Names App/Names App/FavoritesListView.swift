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
        VStack(spacing: 0) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)
                TextField("Search favorites...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .padding(.horizontal)
            .padding(.top, 8)
            
            // Favorites List
            if favorites.isEmpty {
                Spacer()
                VStack(spacing: 16) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.yellow.opacity(0.5))
                    Text("No favorites yet")
                        .font(.title2)
                        .foregroundColor(.gray)
                    Text("Mark people as favorites to see them here")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                Spacer()
            } else {
                List {
                    ForEach(favorites) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            HStack(spacing: 12) {
                                // Photo or placeholder
                                if let photoFileName = person.photoFileName,
                                   let image = ImageManager.shared.loadImage(fileName: photoFileName) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 50, height: 50)
                                        .clipShape(Circle())
                                } else {
                                    Image(systemName: "person.circle.fill")
                                        .foregroundColor(.blue)
                                        .font(.system(size: 40))
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(person.name)
                                            .font(.body)
                                            .fontWeight(.medium)
                                        Image(systemName: "star.fill")
                                            .foregroundColor(.yellow)
                                            .font(.caption)
                                    }
                                    
                                    // Show group badge if person has a group
                                    if let groupId = person.groupId,
                                       let personGroup = groupsViewModel.getGroup(by: groupId) {
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(colorForGroup(personGroup))
                                                .frame(width: 8, height: 8)
                                            Text(personGroup.name)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    
                                    // Show where met if available
                                    if !person.whereMet.isEmpty {
                                        HStack(spacing: 4) {
                                            Image(systemName: "mappin.circle.fill")
                                                .font(.caption2)
                                                .foregroundColor(.blue)
                                            Text(person.whereMet)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    
                                    // Show last contacted if available
                                    if let lastContacted = person.lastContacted {
                                        HStack(spacing: 4) {
                                            Image(systemName: "clock.fill")
                                                .font(.caption2)
                                                .foregroundColor(.green)
                                            Text("Last contacted: \(lastContacted, style: .date)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    
                                    // Show notes preview if available
                                    if !person.notes.isEmpty {
                                        Text(person.notes)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete { offsets in
                        let peopleToDelete = offsets.map { favorites[$0] }
                        for person in peopleToDelete {
                            // Delete associated photos
                            if let photoFileName = person.photoFileName {
                                ImageManager.shared.deleteImage(fileName: photoFileName)
                            }
                            // Remove from viewModel
                            if let index = viewModel.people.firstIndex(where: { $0.id == person.id }) {
                                viewModel.people.remove(at: index)
                            }
                        }
                        viewModel.savePeople()
                    }
                }
            }
        }
        .navigationTitle("Favorites")
        .toolbar {
            if !favorites.isEmpty {
                EditButton()
            }
        }
    }
    
    private func colorForGroup(_ group: Group) -> Color {
        switch group.color {
        case "blue": return .blue
        case "green": return .green
        case "orange": return .orange
        case "purple": return .purple
        case "red": return .red
        case "pink": return .pink
        case "yellow": return .yellow
        case "teal": return .teal
        default: return .blue
        }
    }
}

