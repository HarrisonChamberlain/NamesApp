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
            VStack(spacing: 0) {
                searchBarView
                listView
            }
            
            // Floating microphone button (bottom-right)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        showingVoiceCaptureSheet = true
                    } label: {
                        Image(systemName: "mic.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .frame(width: 60, height: 60)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 2)
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle(group?.name ?? "All People")
        .toolbar {
            toolbarContent
        }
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
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
            TextField("Search names, notes, or where met...", text: $searchText)
                .textFieldStyle(PlainTextFieldStyle())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.systemGray6))
        .cornerRadius(10)
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
    
    private var addNameView: some View {
        HStack {
            TextField("Enter name", text: $newName)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .onSubmit {
                    addName()
                }
            
            // Keep the old quick add button for backward compatibility
            if !newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button(action: addName) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
            }
        }
        .padding()
    }
    
    @ViewBuilder
    private var listView: some View {
        if filteredPeople.isEmpty {
            emptyStateView
        } else {
            peopleListView
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "person.3.fill")
                .font(.system(size: 50))
                .foregroundColor(.gray)
            Text("No people yet")
                .font(.title2)
                .foregroundColor(.gray)
            Text("Add a name above to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
    }
    
    private var peopleListView: some View {
        List {
            // Pinned note section (only show if viewing a group with a pinned note)
            if let groupId = group?.id,
               let currentGroup = groupsViewModel.getGroup(by: groupId),
               let pinnedNote = currentGroup.pinnedNote,
               !pinnedNote.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "pin.fill")
                                .foregroundColor(colorForGroup(currentGroup))
                                .font(.caption)
                            Text("Pinned Note")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                        }
                        Text(makeAttributedString(from: pinnedNote))
                            .font(.body)
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                            .environment(\.openURL, OpenURLAction { url in
                                UIApplication.shared.open(url)
                                return .handled
                            })
                    }
                    .padding(.vertical, 4)
                }
            }
            
            // People list
            ForEach(filteredPeople) { person in
                personRowView(person: person)
            }
            .onDelete { offsets in
                deletePeople(at: offsets)
            }
        }
        .listStyle(.insetGrouped)
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // Flashcards button - only show if there are people with photos
        if !filteredPeople.filter({ $0.photoFileName != nil }).isEmpty {
            ToolbarItem(placement: .navigationBarLeading) {
                NavigationLink(destination: FlashcardView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: group)) {
                    Image(systemName: "square.on.square")
                        .foregroundColor(.blue)
                }
            }
        }
        
        // Plus menu button
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                Button(action: {
                    showingManualPersonEntry = true
                }) {
                    Label("New Person", systemImage: "person.fill.badge.plus")
                }
                
                Button(action: {
                    showingAddGroup = true
                }) {
                    Label("New Group", systemImage: "person.3.fill")
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .foregroundColor(.blue)
            }
        }
        
        if !filteredPeople.isEmpty {
            ToolbarItem(placement: .navigationBarTrailing) {
                EditButton()
            }
        }
        if let currentGroup = group {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    showingEditGroup = true
                }) {
                    Image(systemName: "pencil")
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: OCRScanView(viewModel: viewModel, groupsViewModel: groupsViewModel, group: currentGroup)) {
                    Image(systemName: "doc.text.viewfinder")
                }
            }
        }
    }
    
    // MARK: - Person Row Views
    
    private func personRowView(person: Person) -> some View {
        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
            HStack(spacing: 12) {
                personPhotoView(person: person)
                personInfoView(person: person)
                Spacer()
            }
            .padding(.vertical, 4)
        }
    }
    
    @ViewBuilder
    private func personPhotoView(person: Person) -> some View {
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
    }
    
    private func personInfoView(person: Person) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            nameRow(person: person)
            
            if let groupId = person.groupId,
               let personGroup = groupsViewModel.getGroup(by: groupId) {
                groupRow(group: personGroup)
            }
            
            if !person.whereMet.isEmpty {
                locationRow(whereMet: person.whereMet)
            }
            
            if let lastContacted = person.lastContacted {
                lastContactedRow(date: lastContacted)
            }
            
            if !person.notes.isEmpty {
                notesRow(notes: person.notes)
            }
        }
    }
    
    private func nameRow(person: Person) -> some View {
        HStack(spacing: 6) {
            Text(person.name)
                .font(.body)
                .fontWeight(.medium)
            
            if person.isFavorite {
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
                    .font(.caption)
            }
        }
    }
    
    private func groupRow(group: Group) -> some View {
        let groupColor = colorForGroup(group)
        
        return HStack(spacing: 6) {
            Circle()
                .fill(groupColor)
                .frame(width: 10, height: 10)
            Text(group.name)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(groupColor.opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(groupColor.opacity(0.4), lineWidth: 1)
                )
        )
        .fixedSize(horizontal: true, vertical: false)
    }
    
    private func locationRow(whereMet: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "mappin.circle.fill")
                .font(.caption2)
                .foregroundColor(.blue)
            Text(whereMet)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func lastContactedRow(date: Date) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "clock.fill")
                .font(.caption2)
                .foregroundColor(.green)
            Text("Last contacted: \(date, style: .date)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func notesRow(notes: String) -> some View {
        Text(notes)
            .font(.caption)
            .foregroundColor(.secondary)
            .lineLimit(1)
    }
    
    // MARK: - Actions
    
    private func deletePeople(at offsets: IndexSet) {
        let peopleToDelete = offsets.map { filteredPeople[$0] }
        for person in peopleToDelete {
            if let photoFileName = person.photoFileName {
                ImageManager.shared.deleteImage(fileName: photoFileName)
            }
            if let index = viewModel.people.firstIndex(where: { $0.id == person.id }) {
                viewModel.people.remove(at: index)
            }
        }
        viewModel.savePeople()
    }
    
    private func addName() {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        viewModel.addPerson(name: trimmed, groupId: group?.id)
        newName = ""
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
    
    // MARK: - Helper Methods for Clickable Links
    
    private func makeAttributedString(from text: String) -> AttributedString {
        var attributedString = AttributedString(text)
        
        // Regular expression to find URLs
        let urlPattern = #"(https?://[^\s]+|www\.[^\s]+)"#
        
        if let regex = try? NSRegularExpression(pattern: urlPattern, options: []) {
            let nsString = text as NSString
            let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: nsString.length))
            
            for match in matches.reversed() {
                let matchRange = match.range
                if let swiftRange = Range(matchRange, in: text) {
                    let matchedString = String(text[swiftRange])
                    var urlString = matchedString
                    
                    // Add https:// if it starts with www.
                    if urlString.hasPrefix("www.") {
                        urlString = "https://" + urlString
                    }
                    
                    if let url = URL(string: urlString) {
                        // Convert String.Index range to AttributedString.Index range
                        if let attributedRange = Range(swiftRange, in: attributedString) {
                            attributedString[attributedRange].link = url
                            attributedString[attributedRange].foregroundColor = .blue
                            attributedString[attributedRange].underlineStyle = .single
                        }
                    }
                }
            }
        }
        
        return attributedString
    }
}
