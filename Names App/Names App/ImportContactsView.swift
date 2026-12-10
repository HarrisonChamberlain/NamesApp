//
//  ImportContactsView.swift
//  Names App
//
//  Selective contact import — browse your phone contacts,
//  pick specific people, and import just those.
//  Nothing is imported automatically.
//

import SwiftUI
import Contacts

// MARK: - Contact Row Model

struct ContactEntry: Identifiable {
    let id: String // CNContact.identifier
    let fullName: String
    let firstName: String
    let lastName: String
    let thumbnailData: Data?
    let birthday: DateComponents?
    let phoneNumber: String?
}

// MARK: - Import Contacts View

struct ImportContactsView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    @Environment(\.dismiss) var dismiss

    @State private var contacts: [ContactEntry] = []
    @State private var selectedIds: Set<String> = []
    @State private var searchText = ""
    @State private var permissionStatus: CNAuthorizationStatus = .notDetermined
    @State private var isLoading = true
    @State private var selectedCategoryIds: Set<UUID> = []
    @State private var selectedTier: RelationshipTier = .remember
    @State private var showingImportOptions = false
    @State private var importCount = 0

    private var filteredContacts: [ContactEntry] {
        if searchText.isEmpty {
            return contacts
        }
        let query = searchText.lowercased()
        return contacts.filter {
            $0.fullName.lowercased().contains(query)
        }
    }

    private var existingNames: Set<String> {
        Set(viewModel.people.map { $0.name.lowercased() })
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                switch permissionStatus {
                case .authorized, .limited:
                    contactsList
                case .denied, .restricted:
                    permissionDeniedView
                default:
                    requestingView
                }
            }
            .navigationTitle("Import from Contacts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if !selectedIds.isEmpty {
                        Button("Next (\(selectedIds.count))") {
                            showingImportOptions = true
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.terracotta)
                    }
                }
            }
            .sheet(isPresented: $showingImportOptions) {
                importOptionsSheet
            }
            .onAppear {
                checkPermissionAndLoad()
            }
        }
    }

    // MARK: - Contacts List

    private var contactsList: some View {
        VStack(spacing: 0) {
            // Search
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
                TextField("", text: $searchText, prompt: Text("Search contacts...").foregroundColor(AppColors.textTertiary))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textTertiary)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(AppColors.inputBackground)
            )
            .padding(.horizontal, AppSpacing.xl)
            .padding(.top, AppSpacing.md)

            // Selection summary
            if !selectedIds.isEmpty {
                HStack {
                    Text("\(selectedIds.count) selected")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.terracotta)
                    Spacer()
                    Button("Clear All") {
                        selectedIds.removeAll()
                    }
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
                }
                .padding(.horizontal, AppSpacing.xl)
                .padding(.top, AppSpacing.sm)
            }

            if isLoading {
                Spacer()
                ProgressView()
                    .tint(AppColors.terracotta)
                Text("Loading contacts...")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
                    .padding(.top, AppSpacing.sm)
                Spacer()
            } else if filteredContacts.isEmpty {
                Spacer()
                WarmEmptyState(
                    icon: "person.crop.circle.badge.questionmark",
                    title: searchText.isEmpty ? "No contacts found" : "No matches",
                    subtitle: searchText.isEmpty ? "Your contacts list appears empty" : "Try a different search"
                )
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: AppSpacing.xs) {
                        ForEach(filteredContacts) { contact in
                            contactRow(contact)
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.sm)
                    .padding(.bottom, AppSpacing.xxxl)
                }
            }
        }
    }

    private func contactRow(_ contact: ContactEntry) -> some View {
        let isSelected = selectedIds.contains(contact.id)
        let alreadyExists = existingNames.contains(contact.fullName.lowercased())

        return Button(action: {
            if isSelected {
                selectedIds.remove(contact.id)
            } else {
                selectedIds.insert(contact.id)
            }
        }) {
            HStack(spacing: AppSpacing.md) {
                // Checkmark
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(isSelected ? AppColors.terracotta : AppColors.textTertiary.opacity(0.4))

                // Avatar
                if let data = contact.thumbnailData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppColors.terracotta.opacity(0.1))
                        Text(contact.fullName.prefix(1).uppercased())
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.terracotta.opacity(0.6))
                    }
                    .frame(width: 40, height: 40)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(contact.fullName)
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textPrimary)

                    if alreadyExists {
                        Text("Already in your list")
                            .font(AppTypography.caption2)
                            .foregroundColor(AppColors.amber)
                    } else if let phone = contact.phoneNumber {
                        Text(phone)
                            .font(AppTypography.caption2)
                            .foregroundColor(AppColors.textTertiary)
                    }
                }

                Spacer()

                if alreadyExists {
                    Image(systemName: "person.fill.checkmark")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppColors.amber)
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? AppColors.terracottaLight : AppColors.cardBackground)
                    .shadow(color: Color.black.opacity(isSelected ? 0 : 0.02), radius: 3, x: 0, y: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - Import Options Sheet

    private var importOptionsSheet: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Summary
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Importing")
                                Text("\(selectedIds.count) \(selectedIds.count == 1 ? "person" : "people") from your contacts")
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }

                        // Tier
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                SectionLabel(text: "Relationship Tier")
                                VStack(spacing: AppSpacing.sm) {
                                    ForEach(RelationshipTier.allCases, id: \.self) { tier in
                                        Button(action: {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                selectedTier = tier
                                            }
                                        }) {
                                            HStack(spacing: AppSpacing.md) {
                                                Image(systemName: tier.icon)
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundColor(selectedTier == tier ? .white : AppColors.terracotta)
                                                    .frame(width: 28, height: 28)
                                                    .background(
                                                        RoundedRectangle(cornerRadius: 7)
                                                            .fill(selectedTier == tier ? AppColors.terracotta : AppColors.terracottaLight)
                                                    )
                                                Text(tier.label)
                                                    .font(AppTypography.callout)
                                                    .foregroundColor(AppColors.textPrimary)
                                                Spacer()
                                                if selectedTier == tier {
                                                    Image(systemName: "checkmark")
                                                        .font(.system(size: 12, weight: .bold))
                                                        .foregroundColor(AppColors.terracotta)
                                                }
                                            }
                                            .padding(AppSpacing.sm)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(selectedTier == tier ? AppColors.terracottaLight : Color.clear)
                                            )
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }

                        // Categories
                        WarmCard {
                            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                                SectionLabel(text: "Categories (optional)")
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: AppSpacing.sm)], spacing: AppSpacing.sm) {
                                    ForEach(groupsViewModel.groups) { group in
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
                                        }) {
                                            HStack(spacing: 6) {
                                                Circle().fill(groupColor).frame(width: 8, height: 8)
                                                Text(group.name)
                                                    .font(AppTypography.caption)
                                                    .lineLimit(1)
                                            }
                                            .foregroundColor(isSelected ? .white : groupColor)
                                            .padding(.horizontal, AppSpacing.md)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule().fill(isSelected ? groupColor : groupColor.opacity(0.1))
                                            )
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                                Text("Applied to all imported people — you can change per person later")
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        // Import button
                        PrimaryButton(
                            title: "Import \(selectedIds.count) \(selectedIds.count == 1 ? "Person" : "People")",
                            icon: "person.crop.circle.badge.plus",
                            color: AppColors.sage
                        ) {
                            performImport()
                        }
                        .padding(.bottom, AppSpacing.xl)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.xl)
                }
            }
            .navigationTitle("Import Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { showingImportOptions = false }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    // MARK: - Permission Views

    private var permissionDeniedView: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()
            WarmEmptyState(
                icon: "person.crop.circle.badge.xmark",
                title: "Contacts Access Needed",
                subtitle: "Open Settings to allow Name Tag to read your contacts. Nothing is imported automatically — you always choose."
            )
            Button(action: {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }) {
                Text("Open Settings")
                    .font(AppTypography.headline)
                    .foregroundColor(AppColors.terracotta)
            }
            Spacer()
        }
    }

    private var requestingView: some View {
        VStack(spacing: AppSpacing.xl) {
            Spacer()
            ProgressView()
                .tint(AppColors.terracotta)
            Text("Requesting access...")
                .font(AppTypography.caption)
                .foregroundColor(AppColors.textTertiary)
            Spacer()
        }
    }

    // MARK: - Logic

    private func checkPermissionAndLoad() {
        let store = CNContactStore()
        let status = CNContactStore.authorizationStatus(for: .contacts)
        permissionStatus = status

        switch status {
        case .authorized, .limited:
            loadContacts(store: store)
        case .notDetermined:
            store.requestAccess(for: .contacts) { granted, _ in
                DispatchQueue.main.async {
                    permissionStatus = granted ? .authorized : .denied
                    if granted {
                        loadContacts(store: store)
                    }
                }
            }
        default:
            isLoading = false
        }
    }

    private func loadContacts(store: CNContactStore) {
        DispatchQueue.global(qos: .userInitiated).async {
            let keys: [CNKeyDescriptor] = [
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactThumbnailImageDataKey as CNKeyDescriptor,
                CNContactBirthdayKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactIdentifierKey as CNKeyDescriptor
            ]

            var results: [ContactEntry] = []
            let request = CNContactFetchRequest(keysToFetch: keys)
            request.sortOrder = .givenName

            do {
                try store.enumerateContacts(with: request) { contact, _ in
                    let fullName = [contact.givenName, contact.familyName]
                        .filter { !$0.isEmpty }
                        .joined(separator: " ")
                    guard !fullName.isEmpty else { return }

                    let phone = contact.phoneNumbers.first?.value.stringValue

                    results.append(ContactEntry(
                        id: contact.identifier,
                        fullName: fullName,
                        firstName: contact.givenName,
                        lastName: contact.familyName,
                        thumbnailData: contact.thumbnailImageData,
                        birthday: contact.birthday,
                        phoneNumber: phone
                    ))
                }
            } catch {
                print("Error fetching contacts: \(error)")
            }

            DispatchQueue.main.async {
                contacts = results
                isLoading = false
            }
        }
    }

    private func performImport() {
        let selectedContacts = contacts.filter { selectedIds.contains($0.id) }
        let categoryArray = Array(selectedCategoryIds)

        for contact in selectedContacts {
            // Save photo if available
            var photoFileName: String? = nil
            if let data = contact.thumbnailData, let image = UIImage(data: data) {
                let personId = UUID()
                photoFileName = ImageManager.shared.saveImage(image, for: personId)
            }

            let person = Person(
                name: contact.fullName,
                photoFileName: photoFileName,
                categoryIds: categoryArray,
                relationshipTier: selectedTier,
                lastContacted: Date()
            )
            viewModel.people.append(person)
        }

        viewModel.savePeople()

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        showingImportOptions = false
        dismiss()
    }
}
