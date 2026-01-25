//
//  PersonDetailView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI
import PhotosUI

struct PersonDetailView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let person: Person
    @Environment(\.dismiss) var dismiss
    
    @State private var editedName: String
    @State private var editedNotes: String
    @State private var editedWhereMet: String
    @State private var editedWhenMet: Date
    @State private var isFavorite: Bool
    @State private var selectedGroupId: UUID?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showingImagePicker = false
    @State private var showingDeletePhotoAlert = false
    @State private var currentPhoto: UIImage?
    @State private var showingSaveConfirmation = false
    @State private var hasWhenMet: Bool
    
    init(viewModel: NamesViewModel, groupsViewModel: GroupsViewModel, person: Person) {
        self.viewModel = viewModel
        self.groupsViewModel = groupsViewModel
        self.person = person
        _editedName = State(initialValue: person.name)
        _editedNotes = State(initialValue: person.notes)
        _editedWhereMet = State(initialValue: person.whereMet)
        _editedWhenMet = State(initialValue: person.whenMet ?? Date())
        _hasWhenMet = State(initialValue: person.whenMet != nil)
        _isFavorite = State(initialValue: person.isFavorite)
        _selectedGroupId = State(initialValue: person.groupId)
        
        // Load current photo if available
        if let photoFileName = person.photoFileName,
           let image = ImageManager.shared.loadImage(fileName: photoFileName) {
            _currentPhoto = State(initialValue: image)
        }
    }
    
    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Photo Section
                    VStack(spacing: 16) {
                        ZStack {
                            if let image = currentPhoto {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 180, height: 180)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 3))
                                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 180, height: 180)
                                    .foregroundColor(.gray.opacity(0.5))
                            }
                            
                            // Favorite star overlay
                            if isFavorite {
                                VStack {
                                    HStack {
                                        Spacer()
                                        Image(systemName: "star.fill")
                                            .foregroundColor(.yellow)
                                            .font(.title2)
                                            .shadow(color: .black.opacity(0.3), radius: 2)
                                            .padding(8)
                                    }
                                    Spacer()
                                }
                                .frame(width: 180, height: 180)
                            }
                        }
                        
                        HStack(spacing: 12) {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                Label(currentPhoto != nil ? "Change Photo" : "Add Photo", systemImage: currentPhoto != nil ? "photo.on.rectangle" : "photo")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                            
                            if currentPhoto != nil {
                                Button(action: {
                                    showingDeletePhotoAlert = true
                                }) {
                                    Label("Remove", systemImage: "trash")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(Color.red)
                                        .foregroundColor(.white)
                                        .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                    
                    // Name Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "person.fill")
                                .foregroundColor(.blue)
                                .font(.title3)
                            Text("Name")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        TextField("Enter name", text: $editedName)
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    
                    // Favorite Toggle
                    Button(action: {
                        isFavorite.toggle()
                        viewModel.updatePerson(person, isFavorite: isFavorite)
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: isFavorite ? "star.fill" : "star")
                                .foregroundColor(isFavorite ? .yellow : .gray)
                                .font(.title3)
                            Text(isFavorite ? "Favorite" : "Add to Favorites")
                                .font(.body)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                            Spacer()
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(isFavorite ? Color.yellow.opacity(0.15) : Color(.systemGray6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isFavorite ? Color.yellow.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    // Group Section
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
                            
                            ForEach(groupsViewModel.groups) { group in
                                Button(action: {
                                    selectedGroupId = group.id
                                }) {
                                    HStack {
                                        Circle()
                                            .fill(colorForGroup(group))
                                            .frame(width: 12, height: 12)
                                        Text(group.name)
                                        if selectedGroupId == group.id {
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
                                        .font(.body)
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
                                        .font(.body)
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
                    
                    // Meeting Context Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Image(systemName: "mappin.circle.fill")
                                .foregroundColor(.blue)
                                .font(.title3)
                            Text("Meeting Context")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 12) {
                            TextField("e.g., Church, Work, Mission", text: $editedWhereMet)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                            
                            Toggle("Set date met", isOn: $hasWhenMet)
                            
                            if hasWhenMet {
                                DatePicker("When met", selection: $editedWhenMet, displayedComponents: .date)
                                    .datePickerStyle(.compact)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Last Contacted Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "clock.fill")
                                .foregroundColor(.green)
                                .font(.title3)
                            Text("Last Contacted")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        
                        HStack {
                            if let lastContacted = person.lastContacted {
                                Text(lastContacted, style: .date)
                                    .font(.body)
                                    .foregroundColor(.primary)
                            } else {
                                Text("Not set")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                viewModel.updateLastContacted(for: person)
                                // Show confirmation
                                let generator = UINotificationFeedbackGenerator()
                                generator.notificationOccurred(.success)
                                
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    showingSaveConfirmation = true
                                }
                                
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                        showingSaveConfirmation = false
                                    }
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.caption)
                                    Text("Update")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.green)
                                .cornerRadius(8)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Notes Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "note.text")
                                .foregroundColor(.purple)
                                .font(.title3)
                            Text("Notes")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        TextEditor(text: $editedNotes)
                            .frame(minHeight: 120)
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
                    Button(action: {
                        saveChanges()
                        // Always show confirmation when button is clicked
                        let generator = UINotificationFeedbackGenerator()
                        generator.notificationOccurred(.success)
                        
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            showingSaveConfirmation = true
                        }
                        
                        // Hide confirmation after 1.5 seconds
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                showingSaveConfirmation = false
                            }
                        }
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                            Text("Save Changes")
                                .fontWeight(.semibold)
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            editedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?
                            AnyShapeStyle(LinearGradient(
                                colors: [Color.gray, Color.gray.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )) :
                            AnyShapeStyle(LinearGradient(
                                colors: [Color.blue, Color.blue.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        )
                        .cornerRadius(16)
                        .shadow(color: editedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.clear : Color.blue.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    .disabled(editedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .padding(.bottom, 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            .background(Color(.systemGroupedBackground))
            
            // Save Confirmation Overlay
            if showingSaveConfirmation {
                VStack {
                    Spacer()
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                        Text("Changes Saved")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.green)
                            .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
                    )
                    .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationTitle("Edit Person")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Reload photo if it exists
            if currentPhoto == nil, let photoFileName = person.photoFileName,
               let image = ImageManager.shared.loadImage(fileName: photoFileName) {
                currentPhoto = image
            }
        }
        .onChange(of: selectedPhoto) { newItem in
            Task {
                if let newItem = newItem,
                   let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    // Update the displayed photo immediately
                    currentPhoto = image
                    // Save to viewModel
                    viewModel.updatePerson(person, photo: image)
                }
            }
        }
        .onChange(of: editedWhereMet) { _ in
            saveMeetingContext()
        }
        .onChange(of: editedWhenMet) { _ in
            if hasWhenMet {
                saveMeetingContext()
            }
        }
        .onChange(of: hasWhenMet) { newValue in
            if newValue {
                // When enabling, set to current date if not already set
                if person.whenMet == nil {
                    editedWhenMet = Date()
                }
            }
            saveMeetingContext()
        }
        .onChange(of: selectedGroupId) { _ in
            saveChanges()
        }
        .alert("Remove Photo", isPresented: $showingDeletePhotoAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Remove", role: .destructive) {
                currentPhoto = nil
                viewModel.removePhoto(for: person)
            }
        } message: {
            Text("Are you sure you want to remove this photo?")
        }
    }
    
    private func saveChanges() {
        let trimmedName = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        let trimmedNotes = editedNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedWhereMet = editedWhereMet.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let nameChanged = trimmedName != person.name
        let notesChanged = trimmedNotes != person.notes
        let groupChanged = selectedGroupId != person.groupId
        let favoriteChanged = isFavorite != person.isFavorite
        
        if nameChanged || notesChanged || groupChanged || favoriteChanged {
            viewModel.updatePerson(
                person,
                name: nameChanged ? trimmedName : nil,
                notes: notesChanged ? trimmedNotes : nil,
                groupId: selectedGroupId, // Always pass current groupId to preserve it
                isFavorite: favoriteChanged ? isFavorite : nil
            )
        }
    }
    
    private func saveMeetingContext() {
        let trimmedWhereMet = editedWhereMet.trimmingCharacters(in: .whitespacesAndNewlines)
        let whereMetChanged = trimmedWhereMet != person.whereMet
        let whenMetChanged = hasWhenMet && editedWhenMet != person.whenMet
        let whenMetRemoved = !hasWhenMet && person.whenMet != nil
        
        if whereMetChanged || whenMetChanged || whenMetRemoved {
            viewModel.updatePerson(
                person,
                whereMet: whereMetChanged ? trimmedWhereMet : nil,
                whenMet: hasWhenMet ? editedWhenMet : nil
            )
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

