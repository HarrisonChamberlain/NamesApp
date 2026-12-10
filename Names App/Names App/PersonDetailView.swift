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
    @State private var selectedCategoryIds: Set<UUID>
    @State private var selectedTier: RelationshipTier
    @State private var editedWhyTheyMatter: String
    @State private var editedCloseness: Closeness?
    @State private var editedCadenceDays: Int?
    @State private var editedStatus: PersonStatus
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showingDeletePhotoAlert = false
    @State private var currentPhoto: UIImage?
    @State private var showingSaveConfirmation = false
    @State private var hasWhenMet: Bool
    @State private var connectedThroughId: UUID?
    @State private var hasFollowUp: Bool
    @State private var followUpDate: Date
    @State private var showingAddAction = false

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
        _selectedCategoryIds = State(initialValue: Set(person.categoryIds))
        _selectedTier = State(initialValue: person.relationshipTier)
        _editedWhyTheyMatter = State(initialValue: person.whyTheyMatter)
        _editedCloseness = State(initialValue: person.closeness)
        _editedCadenceDays = State(initialValue: person.cadenceDays)
        _editedStatus = State(initialValue: person.status)
        _connectedThroughId = State(initialValue: person.connectedThroughId)
        _hasFollowUp = State(initialValue: person.followUpDate != nil)
        _followUpDate = State(initialValue: person.followUpDate ?? Calendar.current.date(byAdding: .weekOfYear, value: 1, to: Date())!)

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
                            TextField("", text: $editedName, prompt: Text("Enter name").foregroundColor(AppColors.textTertiary))
                                .font(AppTypography.title)
                                .foregroundColor(AppColors.textPrimary)
                        }
                    }

                    // Relationship tier
                    tierSection

                    // Closeness (my circle)
                    closenessSection

                    // Why they matter
                    whyTheyMatterSection

                    // Favorite toggle
                    favoriteToggle

                    // Categories (multi-select)
                    categoriesSection

                    // Status
                    statusSection

                    // Meeting context
                    WarmCard {
                        VStack(alignment: .leading, spacing: AppSpacing.lg) {
                            SectionLabel(text: "Meeting Context")

                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                HStack(spacing: AppSpacing.sm) {
                                    Image(systemName: "mappin")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(AppColors.terracotta)
                                    TextField("", text: $editedWhereMet, prompt: Text("Where did you meet?").foregroundColor(AppColors.textTertiary))
                                        .font(AppTypography.body)
                                        .foregroundColor(AppColors.textPrimary)
                                }
                                .padding(AppSpacing.md)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.inputBackground)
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

                    // Upcoming calendar events
                    personCalendarSection

                    // Last contacted
                    lastContactedSection

                    // Cadence
                    cadenceSection

                    // Connected through
                    connectedThroughSection

                    // Follow-up reminder
                    followUpSection

                    // Open actions
                    actionsSection

                    // Notes
                    WarmCard {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            SectionLabel(text: "Notes")
                            TextEditor(text: $editedNotes)
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textPrimary)
                                .frame(minHeight: 120)
                                .scrollContentBackground(.hidden)
                                .padding(AppSpacing.sm)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.inputBackground)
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
        .onChange(of: selectedTier) { _ in saveChanges() }
        .onChange(of: editedStatus) { _ in saveChanges() }
        .alert("Remove Photo", isPresented: $showingDeletePhotoAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Remove", role: .destructive) {
                currentPhoto = nil
                viewModel.removePhoto(for: person)
            }
        } message: {
            Text("Are you sure you want to remove this photo?")
        }
        .sheet(isPresented: $showingAddAction) {
            AddActionView(viewModel: viewModel, personId: person.id)
        }
    }

    // MARK: - Tier Section

    private var tierSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "How Do I Want to Invest?")

                VStack(spacing: AppSpacing.sm) {
                    ForEach(RelationshipTier.allCases, id: \.self) { tier in
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedTier = tier
                            }
                        }) {
                            HStack(spacing: AppSpacing.md) {
                                Image(systemName: tier.icon)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(selectedTier == tier ? .white : AppColors.terracotta)
                                    .frame(width: 32, height: 32)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(selectedTier == tier ? AppColors.terracotta : AppColors.terracottaLight)
                                    )

                                Text(tier.label)
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)

                                Spacer()

                                if selectedTier == tier {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(AppColors.terracotta)
                                }
                            }
                            .padding(AppSpacing.md)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(selectedTier == tier ? AppColors.terracottaLight : Color.clear)
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: - Closeness (My Circle)

    private var closenessSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "How Close Are We?")

                HStack(spacing: AppSpacing.sm) {
                    // "Not set" option
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            editedCloseness = nil
                        }
                        saveChanges()
                    }) {
                        Text("—")
                            .font(AppTypography.caption)
                            .foregroundColor(editedCloseness == nil ? .white : AppColors.textTertiary)
                            .frame(width: 36, height: 36)
                            .background(
                                Circle()
                                    .fill(editedCloseness == nil ? AppColors.textTertiary : AppColors.inputBackground)
                            )
                    }

                    ForEach(Closeness.allCases, id: \.self) { level in
                        let isSelected = editedCloseness == level
                        let color = closenessColor(level)
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                editedCloseness = level
                            }
                            saveChanges()
                        }) {
                            VStack(spacing: 3) {
                                Image(systemName: level.icon)
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundColor(isSelected ? .white : color)
                                    .frame(width: 36, height: 36)
                                    .background(
                                        Circle()
                                            .fill(isSelected ? color : color.opacity(0.12))
                                    )
                                Text(level.label)
                                    .font(AppTypography.caption2)
                                    .foregroundColor(isSelected ? color : AppColors.textTertiary)
                            }
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                Text("How close is this relationship right now?")
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    private func closenessColor(_ level: Closeness) -> Color {
        switch level {
        case .inner: return AppColors.terracotta
        case .middle: return AppColors.sage
        case .outer: return AppColors.dustyBlue
        }
    }

    // MARK: - Why They Matter

    private var whyTheyMatterSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Why They Matter Right Now")
                TextField("", text: $editedWhyTheyMatter, prompt: Text("e.g. \"He included me when I was new\"").foregroundColor(AppColors.textTertiary), axis: .vertical)
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(3...6)
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppColors.inputBackground)
                    )
                Text("This helps you remember why you're investing in this relationship")
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    // MARK: - Categories (Multi-select)

    private var categoriesSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                SectionLabel(text: "Categories")

                let groups = groupsViewModel.groups
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: AppSpacing.sm)], spacing: AppSpacing.sm) {
                    ForEach(groups) { group in
                        let isSelected = selectedCategoryIds.contains(group.id)
                        let groupColor = AppColors.groupColor(for: group.color)

                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                if isSelected {
                                    selectedCategoryIds.remove(group.id)
                                } else {
                                    selectedCategoryIds.insert(group.id)
                                }
                            }
                            saveChanges()
                        }) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(groupColor)
                                    .frame(width: 8, height: 8)
                                Text(group.name)
                                    .font(AppTypography.caption)
                                    .lineLimit(1)
                            }
                            .foregroundColor(isSelected ? .white : groupColor)
                            .padding(.horizontal, AppSpacing.md)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(isSelected ? groupColor : groupColor.opacity(0.1))
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                Text("A person can belong to multiple categories")
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    // MARK: - Status

    private var statusSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Status")

                Picker("Status", selection: $editedStatus) {
                    ForEach(PersonStatus.allCases, id: \.self) { status in
                        Text(status.label).tag(status)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    // MARK: - Cadence

    private var cadenceSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Check-in Cadence")

                HStack(spacing: AppSpacing.sm) {
                    ForEach([
                        ("Weekly", 7),
                        ("2 Wks", 14),
                        ("Monthly", 30),
                        ("Quarterly", 90)
                    ], id: \.0) { label, days in
                        let isSelected = editedCadenceDays == days
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                editedCadenceDays = isSelected ? nil : days
                            }
                            saveChanges()
                        }) {
                            Text(label)
                                .font(AppTypography.caption)
                                .foregroundColor(isSelected ? .white : AppColors.sage)
                                .padding(.horizontal, AppSpacing.md)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? AppColors.sage : AppColors.sageLight)
                                )
                        }
                    }
                }

                if let cadence = editedCadenceDays {
                    Text("You want to connect every \(cadence) days")
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                }
            }
        }
    }

    // MARK: - Actions Section

    private var actionsSection: some View {
        let personActions = viewModel.actions(for: person.id)

        return WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    SectionLabel(text: "Actions")
                    Spacer()
                    Button(action: { showingAddAction = true }) {
                        HStack(spacing: 4) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 14))
                            Text("Add")
                                .font(AppTypography.caption)
                        }
                        .foregroundColor(AppColors.terracotta)
                    }
                }

                if personActions.isEmpty {
                    HStack {
                        Spacer()
                        VStack(spacing: AppSpacing.sm) {
                            Image(systemName: "tray")
                                .font(.system(size: 24, weight: .light))
                                .foregroundColor(AppColors.textTertiary.opacity(0.4))
                            Text("No actions yet")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(.vertical, AppSpacing.lg)
                        Spacer()
                    }
                } else {
                    ForEach(personActions.sorted { ($0.status == .done ? 1 : 0) < ($1.status == .done ? 1 : 0) }) { action in
                        actionRow(action)
                    }
                }
            }
        }
    }

    private func actionRow(_ action: RelationshipAction) -> some View {
        let isDone = action.status == .done
        return HStack(spacing: AppSpacing.md) {
            Button(action: {
                var updated = action
                updated.status = isDone ? .idea : .done
                viewModel.updateAction(updated)
            }) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(isDone ? AppColors.sage : AppColors.textTertiary.opacity(0.4))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: action.actionType.icon)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(AppColors.terracotta)
                    Text(action.title)
                        .font(AppTypography.callout)
                        .foregroundColor(isDone ? AppColors.textTertiary : AppColors.textPrimary)
                        .strikethrough(isDone)
                }
                if !action.reason.isEmpty {
                    Text(action.reason)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                        .lineLimit(2)
                }
                if let target = action.targetDate, !isDone {
                    let isOverdue = target < Date()
                    Text(isOverdue ? "Overdue" : "By \(target, style: .date)")
                        .font(AppTypography.caption2)
                        .foregroundColor(isOverdue ? AppColors.error : AppColors.textTertiary)
                }
            }

            Spacer()

            if !isDone {
                Text(action.status.label)
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(AppColors.inputBackground)
                    )
            }
        }
        .padding(AppSpacing.sm)
        .contextMenu {
            Button(role: .destructive) {
                viewModel.deleteAction(action)
            } label: {
                Label("Delete", systemImage: "trash")
            }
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

    // MARK: - Calendar Events for Person

    @ViewBuilder
    private var personCalendarSection: some View {
        let events = CalendarManager.shared.events(for: person.id)

        if !events.isEmpty {
            WarmCard {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack {
                        SectionLabel(text: "Upcoming Events", color: AppColors.dustyBlue)
                        Spacer()
                        Image(systemName: "calendar")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(AppColors.dustyBlue)
                    }

                    ForEach(events) { event in
                        HStack(spacing: AppSpacing.md) {
                            VStack(spacing: 1) {
                                Text(event.startDate, format: .dateTime.month(.abbreviated).day())
                                    .font(AppTypography.caption)
                                    .foregroundColor(AppColors.dustyBlue)
                                Text(event.startDate, format: .dateTime.hour().minute())
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                            .frame(width: 50)

                            RoundedRectangle(cornerRadius: 2)
                                .fill(AppColors.dustyBlue)
                                .frame(width: 3, height: 28)

                            Text(event.title)
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textPrimary)
                                .lineLimit(1)

                            Spacer()
                        }
                    }
                }
            }
        }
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

    // MARK: - Connected Through

    private var connectedThroughSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Connected Through")

                Menu {
                    Button(action: {
                        connectedThroughId = nil
                        viewModel.updateConnectedThrough(for: person, connectedThroughId: nil)
                    }) {
                        HStack {
                            Text("None")
                            if connectedThroughId == nil { Image(systemName: "checkmark") }
                        }
                    }

                    ForEach(viewModel.people.filter { $0.id != person.id }.sorted { $0.name < $1.name }) { otherPerson in
                        Button(action: {
                            connectedThroughId = otherPerson.id
                            viewModel.updateConnectedThrough(for: person, connectedThroughId: otherPerson.id)
                        }) {
                            HStack {
                                Text(otherPerson.name)
                                if connectedThroughId == otherPerson.id { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: AppSpacing.md) {
                        Image(systemName: "person.line.dotted.person")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(AppColors.sage)

                        if let connectedId = connectedThroughId,
                           let connector = viewModel.people.first(where: { $0.id == connectedId }) {
                            Text(connector.name)
                                .font(AppTypography.body)
                                .fontWeight(.medium)
                                .foregroundColor(AppColors.textPrimary)
                        } else {
                            Text("Who introduced you?")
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
                            .fill(AppColors.inputBackground)
                    )
                }
                .buttonStyle(PlainButtonStyle())

                Text("Links this person in the network map")
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    // MARK: - Follow-up Reminder

    private var followUpSection: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Follow-up Reminder")

                Toggle(isOn: $hasFollowUp) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "bell")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(AppColors.amber)
                        Text("Set reminder")
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textPrimary)
                    }
                }
                .tint(AppColors.amber)
                .onChange(of: hasFollowUp) { newValue in
                    if newValue {
                        viewModel.updateFollowUp(for: person, date: followUpDate)
                    } else {
                        viewModel.updateFollowUp(for: person, date: nil)
                    }
                }

                if hasFollowUp {
                    HStack(spacing: AppSpacing.sm) {
                        ForEach([
                            ("1W", 7),
                            ("2W", 14),
                            ("1M", 30),
                            ("3M", 90)
                        ], id: \.0) { label, days in
                            Button(action: {
                                followUpDate = Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
                                viewModel.updateFollowUp(for: person, date: followUpDate)
                            }) {
                                Text(label)
                                    .font(AppTypography.caption)
                                    .foregroundColor(AppColors.amber)
                                    .padding(.horizontal, AppSpacing.md)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(AppColors.amber.opacity(0.12))
                                    )
                            }
                        }
                    }

                    DatePicker("Follow up by", selection: $followUpDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .tint(AppColors.amber)
                        .font(AppTypography.body)
                        .onChange(of: followUpDate) { newDate in
                            viewModel.updateFollowUp(for: person, date: newDate)
                        }

                    if followUpDate < Date() {
                        HStack(spacing: AppSpacing.xs) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 11))
                            Text("Overdue")
                                .font(AppTypography.caption)
                        }
                        .foregroundColor(AppColors.error)
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func saveChanges() {
        let trimmedName = editedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        viewModel.updatePerson(
            person,
            name: trimmedName != person.name ? trimmedName : nil,
            notes: editedNotes != person.notes ? editedNotes : nil,
            categoryIds: Array(selectedCategoryIds),
            relationshipTier: selectedTier,
            closeness: editedCloseness,
            whyTheyMatter: editedWhyTheyMatter,
            cadenceDays: editedCadenceDays,
            status: editedStatus,
            isFavorite: isFavorite != person.isFavorite ? isFavorite : nil
        )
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

// MARK: - Add Action Sheet

struct AddActionView: View {
    @ObservedObject var viewModel: NamesViewModel
    let personId: UUID
    @Environment(\.dismiss) var dismiss

    @State private var selectedType: ActionType = .thankYou
    @State private var reason: String = ""
    @State private var targetDate: Date = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: Date())!
    @State private var hasTargetDate: Bool = false
    @State private var contextNotes: String = ""

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Action type
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Action Type")

                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: AppSpacing.sm)], spacing: AppSpacing.sm) {
                                    ForEach(ActionType.allCases, id: \.self) { type in
                                        let isSelected = selectedType == type
                                        Button(action: {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                selectedType = type
                                            }
                                        }) {
                                            VStack(spacing: 6) {
                                                Image(systemName: type.icon)
                                                    .font(.system(size: 18, weight: .medium))
                                                Text(type.label)
                                                    .font(AppTypography.caption2)
                                                    .lineLimit(1)
                                            }
                                            .foregroundColor(isSelected ? .white : AppColors.terracotta)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, AppSpacing.md)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(isSelected ? AppColors.terracotta : AppColors.terracottaLight)
                                            )
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }

                        // Reason
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: selectedType == .thankYou ? "What are you thankful for?" : "Why?")
                                TextField("", text: $reason, prompt: Text(reasonPlaceholder).foregroundColor(AppColors.textTertiary), axis: .vertical)
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .lineLimit(2...4)
                                    .padding(AppSpacing.md)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.inputBackground)
                                    )
                            }
                        }

                        // Target date
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                Toggle(isOn: $hasTargetDate) {
                                    HStack(spacing: AppSpacing.sm) {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(AppColors.amber)
                                        Text("Set a target date")
                                            .font(AppTypography.body)
                                            .foregroundColor(AppColors.textPrimary)
                                    }
                                }
                                .tint(AppColors.amber)

                                if hasTargetDate {
                                    DatePicker("By", selection: $targetDate, displayedComponents: .date)
                                        .datePickerStyle(.compact)
                                        .tint(AppColors.amber)
                                        .font(AppTypography.body)
                                }
                            }
                        }

                        // Notes
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Notes (optional)")
                                TextField("", text: $contextNotes, prompt: Text("Any extra context...").foregroundColor(AppColors.textTertiary), axis: .vertical)
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .lineLimit(2...4)
                                    .padding(AppSpacing.md)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(AppColors.inputBackground)
                                    )
                            }
                        }

                        // Save
                        PrimaryButton(
                            title: "Add Action",
                            icon: "plus.circle.fill",
                            color: AppColors.sage,
                            isEnabled: true
                        ) {
                            let action = RelationshipAction(
                                personId: personId,
                                actionType: selectedType,
                                reason: reason,
                                targetDate: hasTargetDate ? targetDate : nil,
                                contextNotes: contextNotes
                            )
                            viewModel.addAction(action)
                            dismiss()
                        }
                        .padding(.bottom, AppSpacing.xl)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                }
            }
            .navigationTitle("New Action")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    private var reasonPlaceholder: String {
        switch selectedType {
        case .thankYou: return "e.g. \"Helped me move last weekend\""
        case .prayFor: return "e.g. \"Going through a hard time\" or \"New job transition\""
        case .followUp: return "e.g. \"Check in about the new job\""
        case .invite: return "e.g. \"Invite to dinner this month\""
        case .checkIn: return "e.g. \"See how they're doing\""
        case .birthday: return "e.g. \"Birthday on March 15\""
        case .congratulate: return "e.g. \"Got promoted\""
        case .custom: return "What do you want to do?"
        }
    }
}
