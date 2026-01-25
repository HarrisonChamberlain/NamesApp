//
//  GroupsListView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI

struct GroupsListView: View {
    @StateObject private var groupsViewModel = GroupsViewModel()
    @StateObject private var namesViewModel = NamesViewModel()
    @State private var showingAddGroup = false
    @State private var showingVoiceCaptureSheet = false
    @State private var showingManualPersonEntry = false
    @State private var showingSettings = false
    @State private var newGroupName = ""
    @State private var groupSortOrder: GroupSortOrder = .alphabetical
    
    enum GroupSortOrder: String, CaseIterable {
        case alphabetical = "A-Z"
        case byPeopleCount = "Most People"
    }
    
    /// Groups sorted based on current sort order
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
                List {
                // All People Section
                NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: nil)) {
                    HStack {
                        Image(systemName: "person.3.fill")
                            .foregroundColor(.blue)
                            .font(.title2)
                            .frame(width: 40)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("All People")
                                .font(.headline)
                            Text("\(namesViewModel.allPeople().count) people")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // Groups Section
                Section(header: groupsSectionHeader) {
                    ForEach(sortedGroups) { group in
                        NavigationLink(destination: PeopleListView(viewModel: namesViewModel, groupsViewModel: groupsViewModel, group: group)) {
                            HStack {
                                Circle()
                                    .fill(colorForGroup(group))
                                    .frame(width: 12, height: 12)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(group.name)
                                        .font(.headline)
                                    Text("\(namesViewModel.people(in: group.id).count) people")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete(perform: deleteGroups)
                }
            }
            //HI MOM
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
            .navigationTitle("Names App")
            .toolbar {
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
                        
                        Divider()
                        
                        Button(action: {
                            showingSettings = true
                        }) {
                            Label("Settings", systemImage: "gearshape.fill")
                        }
                    } label: {
                        Image(systemName: "plus")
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
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }
    
    private func deleteGroups(at offsets: IndexSet) {
        let groupsToDelete = offsets.map { sortedGroups[$0] }
        for group in groupsToDelete {
            groupsViewModel.deleteGroup(group)
        }
    }
    
    private var groupsSectionHeader: some View {
        HStack {
            Text("Groups")
            Spacer()
            Picker("Sort", selection: $groupSortOrder) {
                ForEach(GroupSortOrder.allCases, id: \.self) { order in
                    Text(order.rawValue).tag(order)
                }
            }
            .pickerStyle(.menu)
            .textCase(nil)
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

struct AddGroupView: View {
    @ObservedObject var groupsViewModel: GroupsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var groupName = ""
    @State private var selectedColor = "blue"
    
    let colors = [
        ("blue", Color.blue),
        ("green", Color.green),
        ("orange", Color.orange),
        ("purple", Color.purple),
        ("red", Color.red),
        ("pink", Color.pink),
        ("yellow", Color.yellow),
        ("teal", Color.teal)
    ]
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Group Name")) {
                    TextField("Enter group name", text: $groupName)
                }
                
                Section(header: Text("Color")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 20) {
                        ForEach(colors, id: \.0) { color in
                            Circle()
                                .fill(color.1)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .stroke(selectedColor == color.0 ? Color.primary : Color.clear, lineWidth: 3)
                                )
                                .onTapGesture {
                                    selectedColor = color.0
                                }
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("New Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        groupsViewModel.addGroup(name: groupName, color: selectedColor)
                        dismiss()
                    }
                    .disabled(groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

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
    
    let colors = [
        ("blue", Color.blue),
        ("green", Color.green),
        ("orange", Color.orange),
        ("purple", Color.purple),
        ("red", Color.red),
        ("pink", Color.pink),
        ("yellow", Color.yellow),
        ("teal", Color.teal)
    ]
    
    /// Other groups that this group can be merged into
    private var otherGroups: [Group] {
        groupsViewModel.groups.filter { $0.id != group.id }
    }
    
    /// Number of people in this group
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
            Form {
                Section(header: Text("Group Name")) {
                    TextField("Enter group name", text: $groupName)
                }
                
                Section(header: Text("Color")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 20) {
                        ForEach(colors, id: \.0) { color in
                            Circle()
                                .fill(color.1)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .stroke(selectedColor == color.0 ? Color.primary : Color.clear, lineWidth: 3)
                                )
                                .onTapGesture {
                                    selectedColor = color.0
                                }
                        }
                    }
                    .padding(.vertical)
                }
                
                Section(header: Text("Pinned Note"), footer: Text("This note will appear at the top of the group's people list")) {
                    TextEditor(text: $pinnedNote)
                        .frame(minHeight: 100)
                }
                
                // Merge Groups Section
                if !otherGroups.isEmpty {
                    Section(header: Text("Merge Groups"), footer: Text("Move all \(peopleCount) people from \"\(group.name)\" into another group, then delete this group.")) {
                        Picker("Merge into", selection: $mergeTargetId) {
                            Text("Select a group...").tag(nil as UUID?)
                            ForEach(otherGroups) { targetGroup in
                                HStack {
                                    Circle()
                                        .fill(colorForGroup(targetGroup))
                                        .frame(width: 10, height: 10)
                                    Text(targetGroup.name)
                                }
                                .tag(targetGroup.id as UUID?)
                            }
                        }
                        
                        if mergeTargetId != nil {
                            Button(role: .destructive) {
                                showingMergeConfirmation = true
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.triangle.merge")
                                    Text("Merge & Delete This Group")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Edit Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmedNote = pinnedNote.trimmingCharacters(in: .whitespacesAndNewlines)
                        groupsViewModel.updateGroup(group, name: groupName, color: selectedColor, pinnedNote: trimmedNote.isEmpty ? nil : trimmedNote)
                        dismiss()
                    }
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
        
        // Move all people from this group to the target group
        namesViewModel.movePeople(fromGroupId: group.id, toGroupId: targetId)
        
        // Delete this group
        groupsViewModel.deleteGroup(group)
        
        // Dismiss the sheet
        dismiss()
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

