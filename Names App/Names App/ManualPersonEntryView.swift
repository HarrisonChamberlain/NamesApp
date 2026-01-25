//
//  ManualPersonEntryView.swift
//  Names App
//
//  Created for Manual Person Entry feature
//

import SwiftUI

struct ManualPersonEntryView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group?
    
    @Environment(\.dismiss) var dismiss
    
    @State private var name: String = ""
    @State private var selectedGroupId: UUID?
    @State private var whereMet: String = ""
    @State private var whenMet: Date = Date()
    @State private var hasWhenMet: Bool = false
    @State private var notes: String = ""
    @State private var keyFacts: [String] = [""]
    @State private var followUps: [String] = [""]
    
    init(viewModel: NamesViewModel, groupsViewModel: GroupsViewModel, group: Group? = nil) {
        self.viewModel = viewModel
        self.groupsViewModel = groupsViewModel
        self.group = group
        // Initialize selectedGroupId with context group if available
        _selectedGroupId = State(initialValue: group?.id)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "person.fill.badge.plus")
                                .foregroundColor(.blue)
                                .font(.title3)
                            Text("Add New Person")
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        Text("Enter the person's information below")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)
                    
                    // Name Card - Most prominent
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "person.fill")
                                .foregroundColor(.blue)
                                .font(.title3)
                            Text("Name")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        TextField("Enter name", text: $name)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    
                    // Group Selection
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "person.3.fill")
                                .foregroundColor(selectedGroupId != nil && groupsViewModel.getGroup(by: selectedGroupId) != nil ? colorForGroup(groupsViewModel.getGroup(by: selectedGroupId)!) : .gray)
                                .font(.title3)
                            Text("Group")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        Menu {
                            Button(action: {
                                selectedGroupId = nil
                            }) {
                                HStack {
                                    Text("No Group")
                                    if selectedGroupId == nil {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            
                            ForEach(groupsViewModel.groups) { groupOption in
                                Button(action: {
                                    selectedGroupId = groupOption.id
                                }) {
                                    HStack {
                                        Circle()
                                            .fill(colorForGroup(groupOption))
                                            .frame(width: 12, height: 12)
                                        Text(groupOption.name)
                                        if selectedGroupId == groupOption.id {
                                            Spacer()
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 12) {
                                if let selectedGroupId = selectedGroupId,
                                   let selectedGroup = groupsViewModel.getGroup(by: selectedGroupId) {
                                    Circle()
                                        .fill(colorForGroup(selectedGroup))
                                        .frame(width: 24, height: 24)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.white, lineWidth: 2)
                                        )
                                        .shadow(color: colorForGroup(selectedGroup).opacity(0.4), radius: 4, x: 0, y: 2)
                                    
                                    Text(selectedGroup.name)
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                } else {
                                    Circle()
                                        .fill(Color.gray)
                                        .frame(width: 24, height: 24)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.white, lineWidth: 2)
                                        )
                                    
                                    Text("No Group")
                                        .font(.title3)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill((selectedGroupId != nil && groupsViewModel.getGroup(by: selectedGroupId) != nil) ? colorForGroup(groupsViewModel.getGroup(by: selectedGroupId)!).opacity(0.1) : Color.gray.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke((selectedGroupId != nil && groupsViewModel.getGroup(by: selectedGroupId) != nil) ? colorForGroup(groupsViewModel.getGroup(by: selectedGroupId)!).opacity(0.3) : Color.gray.opacity(0.3), lineWidth: 2)
                                    )
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    
                    // Where Met
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "mappin.circle.fill")
                                .foregroundColor(.blue)
                                .font(.title3)
                            Text("Where Met")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        TextField("e.g., Church, Work, Mission", text: $whereMet)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // When Met
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "calendar")
                                .foregroundColor(.green)
                                .font(.title3)
                            Text("When Met")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        Toggle("Set date", isOn: $hasWhenMet)
                        
                        if hasWhenMet {
                            DatePicker("", selection: $whenMet, displayedComponents: .date)
                                .datePickerStyle(.compact)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Key Facts
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                                .font(.title3)
                            Text("Key Facts")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(keyFacts.indices, id: \.self) { index in
                                HStack {
                                    Text("•")
                                        .foregroundColor(.blue)
                                        .fontWeight(.bold)
                                    TextField("Enter a key fact", text: Binding(
                                        get: { keyFacts[index] },
                                        set: { keyFacts[index] = $0 }
                                    ))
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    
                                    if keyFacts.count > 1 {
                                        Button(action: {
                                            keyFacts.remove(at: index)
                                        }) {
                                            Image(systemName: "minus.circle.fill")
                                                .foregroundColor(.red)
                                        }
                                    }
                                }
                            }
                            
                            Button(action: {
                                keyFacts.append("")
                            }) {
                                HStack {
                                    Image(systemName: "plus.circle")
                                    Text("Add Key Fact")
                                }
                                .font(.subheadline)
                                .foregroundColor(.blue)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Follow-ups
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "arrow.right.circle.fill")
                                .foregroundColor(.orange)
                                .font(.title3)
                            Text("Follow-ups")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(followUps.indices, id: \.self) { index in
                                HStack {
                                    Text("→")
                                        .foregroundColor(.orange)
                                        .fontWeight(.bold)
                                    TextField("Enter a follow-up", text: Binding(
                                        get: { followUps[index] },
                                        set: { followUps[index] = $0 }
                                    ))
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    
                                    if followUps.count > 1 {
                                        Button(action: {
                                            followUps.remove(at: index)
                                        }) {
                                            Image(systemName: "minus.circle.fill")
                                                .foregroundColor(.red)
                                        }
                                    }
                                }
                            }
                            
                            Button(action: {
                                followUps.append("")
                            }) {
                                HStack {
                                    Image(systemName: "plus.circle")
                                    Text("Add Follow-up")
                                }
                                .font(.subheadline)
                                .foregroundColor(.orange)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Notes
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "note.text")
                                .foregroundColor(.purple)
                                .font(.title3)
                            Text("Notes")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                            .padding(4)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Save Button
                    Button {
                        savePerson()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                            Text("Save Person")
                                .fontWeight(.semibold)
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            isSaveButtonEnabled ?
                            AnyShapeStyle(LinearGradient(
                                colors: [Color.green, Color.green.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )) :
                            AnyShapeStyle(LinearGradient(
                                colors: [Color.gray, Color.gray.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        )
                        .cornerRadius(16)
                        .shadow(color: isSaveButtonEnabled ? Color.green.opacity(0.3) : Color.clear, radius: 10, x: 0, y: 5)
                    }
                    .disabled(!isSaveButtonEnabled)
                    .padding(.top, 8)
                    .padding(.bottom, 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Add Person")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var isSaveButtonEnabled: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func savePerson() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        // Format notes with bullet points
        var notesContent: [String] = []
        
        // Add key facts as bullets (filter out empty ones)
        let validKeyFacts = keyFacts.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for fact in validKeyFacts {
            notesContent.append("• \(fact)")
        }
        
        // Add follow-ups with arrow prefix (filter out empty ones)
        let validFollowUps = followUps.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for followUp in validFollowUps {
            notesContent.append("→ \(followUp)")
        }
        
        // Add general notes
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            notesContent.append(trimmedNotes)
        }
        
        let formattedNotes = notesContent.isEmpty ? "" : notesContent.joined(separator: "\n")
        let trimmedWhereMet = whereMet.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Use selectedGroupId if set, otherwise use context group
        let finalGroupId = selectedGroupId ?? group?.id
        
        // Create new person
        let person = Person(
            name: trimmedName,
            notes: formattedNotes,
            groupId: finalGroupId,
            whereMet: trimmedWhereMet,
            whenMet: hasWhenMet ? whenMet : nil,
            lastContacted: Date()
        )
        
        viewModel.people.append(person)
        viewModel.savePeople()
        
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // Dismiss sheet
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

#Preview {
    ManualPersonEntryView(
        viewModel: NamesViewModel(),
        groupsViewModel: GroupsViewModel(),
        group: nil
    )
}

