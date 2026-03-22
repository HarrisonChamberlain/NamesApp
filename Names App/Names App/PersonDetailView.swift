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

        if let photoFileName = person.photoFileName,
           let image = ImageManager.shared.loadImage(fileName: photoFileName) {
            _currentPhoto = State(initialValue: image)
        }
    }

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            ScrollView {
                VStack(spacing: AppSpacing.xl) {
                    // Photo section
                    photoSection
                        .padding(.top, AppSpacing.md)

                    // Name card
                    WarmCard {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            SectionLabel(text: "Name")
                            TextField("Enter name", text: $editedName)
                                .font(AppTypography.title)
                                .foregroundColor(AppColors.textPrimary)
                        }
                    }

                    // Favorite toggle
                    favoriteToggle

                    // Group selection
                    WarmCard {
                        VStack(alignment: .leading, spacing: AppSpacing.lg) {
                            SectionLabel(text: "Group")
                            groupSelector
                        }
                    }

                    // Meeting context
                    WarmCard {
                        VStack(alignment: .leading, spacing: AppSpacing.lg) {
                            SectionLabel(text: "Meeting Context")

                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                HStack(spacing: AppSpacing.sm) {
                                    Image(systemName: "mappin")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(AppColors.terracotta)
                                    TextField("Where did you meet?", text: $editedWhereMet)
                                        .font(AppTypography.body)
                                }
                                .padding(AppSpacing.md)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.warmCream)
                                )

                                Toggle(isOn: $hasWhenMet) {
                                    HStack(spacing: AppSpacing.sm) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(AppColors.sage)
                                        Text("Set date met")
                                            .font(AppTypography.body)
                                            .foregroundColor(AppColors.textPrimary)
                                    }
                                }
                                .tint(AppColors.sage)

                                if hasWhenMet {
                                    DatePicker("When met", selection: $editedWhenMet, displayedComponents: .date)
                                        .datePickerStyle(.compact)
                                        .tint(AppColors.terracotta)
                                        .font(AppTypography.body)
                                }
                            }
                        }
                    }

                    // Last contacted
                    lastContactedSection

                    // Notes
                    WarmCard {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            SectionLabel(text: "Notes")
                            TextEditor(text: $editedNotes)
                                .font(AppTypography.body)
                                .frame(minHeight: 120)
                                .scrollContentBackground(.hidden)
                                .padding(AppSpacing.sm)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.warmCream)
                                )
                        }
                    }

                    // Save button
                    PrimaryButton(
                        title: "Save Changes",
                        icon: "checkmark.circle.fill",
                        isEnabled: !editedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        saveChanges()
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
                    }
                    .padding(.bottom, AppSpacing.xl)
                }
                .padding(.horizontal, AppSpacing.xl)
            }

            // Save confirmation toast
            if showingSaveConfirmation {
                VStack {
                    Spacer()
                    HStack(spacing: AppSpacing.md) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                        Text("Saved")
                            .font(AppTypography.headline)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, AppSpacing.xxl)
                    .padding(.vertical, AppSpacing.lg)
                    .background(
                        Capsule()
                            .fill(AppColors.sage)
                            .shadow(color: AppColors.sage.opacity(0.3), radius: 12, x: 0, y: 6)
                    )
                    .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationTitle("Edit Person")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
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
                    currentPhoto = image
                    viewModel.updatePerson(person, photo: image)
                }
            }
        }
        .onChange(of: editedWhereMet) { _ in saveMeetingContext() }
        .onChange(of: editedWhenMet) { _ in
            if hasWhenMet { saveMeetingContext() }
        }
        .onChange(of: hasWhenMet) { newValue in
            if newValue && person.whenMet == nil {
                editedWhenMet = Date()
            }
            saveMeetingContext()
        }
        .onChange(of: selectedGroupId) { _ in saveChanges() }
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

    // MARK: - Photo Section

    private var photoSection: some View {
        VStack(spacing: AppSpacing.lg) {
            ZStack {
                if let image = currentPhoto {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 160, height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 40))
                        .overlay(
                            RoundedRectangle(cornerRadius: 40)
                                .stroke(AppColors.cardBackground, lineWidth: 4)
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 8)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 40)
                            .fill(
                                LinearGradient(
                                    colors: [AppColors.terracotta.opacity(0.12), AppColors.terracotta.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text(editedName.prefix(1).uppercased())
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.terracotta.opacity(0.5))
                    }
                    .frame(width: 160, height: 160)
                }

                // Favorite badge
                if isFavorite {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "star.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(AppColors.favoriteGold)
                                .padding(8)
                                .background(
                                    Circle()
                                        .fill(AppColors.cardBackground)
                                        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                                )
                        }
                        Spacer()
                    }
                    .frame(width: 160, height: 160)
                }
            }

            // Photo buttons
            HStack(spacing: AppSpacing.md) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: currentPhoto != nil ? "photo.on.rectangle" : "photo")
                            .font(.system(size: 13, weight: .medium))
                        Text(currentPhoto != nil ? "Change" : "Add Photo")
                            .font(AppTypography.callout)
                    }
                    .foregroundColor(AppColors.terracotta)
                    .padding(.horizontal, AppSpacing.lg)
                    .padding(.vertical, AppSpacing.sm)
                    .background(
                        Capsule()
                            .fill(AppColors.terracottaLight)
                    )
                }

                if currentPhoto != nil {
                    Button(action: { showingDeletePhotoAlert = true }) {
                        HStack(spacing: 6) {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .medium))
                            Text("Remove")
                                .font(AppTypography.callout)
                        }
                        .foregroundColor(AppColors.error)
                        .padding(.horizontal, AppSpacing.lg)
                        .padding(.vertical, AppSpacing.sm)
                        .background(
                            Capsule()
                                .fill(AppColors.error.opacity(0.08))
                        )
                    }
                }
            }
        }
    }

    // MARK: - Favorite Toggle

    private var favoriteToggle: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isFavorite.toggle()
            }
            viewModel.updatePerson(person, isFavorite: isFavorite)
        }) {
            HStack(spacing: AppSpacing.md) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isFavorite ? AppColors.favoriteGold : AppColors.textTertiary)
                    .scaleEffect(isFavorite ? 1.1 : 1.0)

                Text(isFavorite ? "Favorite" : "Add to Favorites")
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)

                Spacer()
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isFavorite ? AppColors.favoriteGold.opacity(0.08) : AppColors.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isFavorite ? AppColors.favoriteGold.opacity(0.2) : Color.clear, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(isFavorite ? 0 : 0.03), radius: 6, x: 0, y: 2)
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    // MARK: - Group Selector

    private var groupSelector: some View {
        Menu {
            Button(action: { selectedGroupId = nil }) {
                HStack {
                    Text("No Group")
                    if selectedGroupId == nil { Image(systemName: "checkmark") }
                }
            }

            ForEach(groupsViewModel.groups) { group in
                Button(action: { selectedGroupId = group.id }) {
                    HStack {
                        Circle()
                            .fill(AppColors.groupColor(for: group.color))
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
            HStack(spacing: AppSpacing.md) {
                if let selectedGroupId = selectedGroupId,
                   let selectedGroup = groupsViewModel.getGroup(by: selectedGroupId) {
                    let groupColor = AppColors.groupColor(for: selectedGroup.color)
                    Circle()
                        .fill(groupColor)
                        .frame(width: 20, height: 20)
                    Text(selectedGroup.name)
                        .font(AppTypography.body)
                        .fontWeight(.medium)
                        .foregroundColor(AppColors.textPrimary)
                } else {
                    Circle()
                        .fill(AppColors.textTertiary.opacity(0.3))
                        .frame(width: 20, height: 20)
                    Text("No Group")
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textTertiary)
                }

                Spacer()

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppColors.warmCream)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - Last Contacted

    private var lastContactedSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Last Contacted")

                HStack {
                    if let lastContacted = person.lastContacted {
                        HStack(spacing: AppSpacing.sm) {
                            Image(systemName: "clock")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(AppColors.sage)
                            Text(lastContacted, style: .date)
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textPrimary)
                        }
                    } else {
                        Text("Not set")
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textTertiary)
                    }

                    Spacer()

                    Button(action: {
                        viewModel.updateLastContacted(for: person)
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
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 12, weight: .medium))
                            Text("Update")
                                .font(AppTypography.caption)
                        }
                        .foregroundColor(AppColors.sage)
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(AppColors.sageLight)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func saveChanges() {
        let trimmedName = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let trimmedNotes = editedNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let nameChanged = trimmedName != person.name
        let notesChanged = trimmedNotes != person.notes
        let groupChanged = selectedGroupId != person.groupId
        let favoriteChanged = isFavorite != person.isFavorite

        if nameChanged || notesChanged || groupChanged || favoriteChanged {
            viewModel.updatePerson(
                person,
                name: nameChanged ? trimmedName : nil,
                notes: notesChanged ? trimmedNotes : nil,
                groupId: selectedGroupId,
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
}
