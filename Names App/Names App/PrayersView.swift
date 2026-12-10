//
//  PrayersView.swift
//  Names App
//
//  Prayer journal — structured entries with customizable prompts,
//  bullet-point items, and optional linked people.
//

import SwiftUI

struct PrayersView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    @State private var selectedFilter: PrayerFilter = .all
    @State private var showingAddSheet = false
    @State private var showingPromptSettings = false

    enum PrayerFilter: String, CaseIterable {
        case all = "All"
        case withPeople = "People"
        case answered = "Answered"
    }

    private var filteredPrayers: [Prayer] {
        let base: [Prayer]
        switch selectedFilter {
        case .all:
            base = viewModel.prayers.filter { !$0.isAnswered }
        case .withPeople:
            base = viewModel.prayers.filter { !$0.personIds.isEmpty && !$0.isAnswered }
        case .answered:
            base = viewModel.prayers.filter { $0.isAnswered }
        }
        return base.sorted { $0.dateCreated > $1.dateCreated }
    }

    private var groupedPrayers: [(String, [Prayer])] {
        let calendar = Calendar.current
        let now = Date()
        var groups: [String: [Prayer]] = [:]
        var order: [String] = []

        for prayer in filteredPrayers {
            let key: String
            if calendar.isDateInToday(prayer.dateCreated) {
                key = "Today"
            } else if calendar.isDateInYesterday(prayer.dateCreated) {
                key = "Yesterday"
            } else if let weekAgo = calendar.date(byAdding: .day, value: -7, to: now),
                      prayer.dateCreated > weekAgo {
                key = "This Week"
            } else if let monthAgo = calendar.date(byAdding: .month, value: -1, to: now),
                      prayer.dateCreated > monthAgo {
                key = "This Month"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "MMMM yyyy"
                key = formatter.string(from: prayer.dateCreated)
            }

            if groups[key] == nil {
                groups[key] = []
                order.append(key)
            }
            groups[key]?.append(prayer)
        }

        return order.compactMap { key in
            guard let prayers = groups[key] else { return nil }
            return (key, prayers)
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Prayers")
                                .font(AppTypography.largeTitle)
                                .foregroundColor(AppColors.textPrimary)

                            let activeCount = viewModel.prayers.filter { !$0.isAnswered }.count
                            let answeredCount = viewModel.prayers.filter { $0.isAnswered }.count
                            if activeCount > 0 || answeredCount > 0 {
                                Text("\(activeCount) active\(answeredCount > 0 ? "  ·  \(answeredCount) answered" : "")")
                                    .font(AppTypography.callout)
                                    .foregroundColor(AppColors.textTertiary)
                            }
                        }

                        Spacer()

                        Button(action: { showingPromptSettings = true }) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                                .padding(10)
                                .background(
                                    Circle()
                                        .fill(AppColors.cardBackground)
                                        .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
                                )
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.sm)

                    // Filter pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: AppSpacing.sm) {
                            ForEach(PrayerFilter.allCases, id: \.self) { filter in
                                filterPill(filter)
                            }
                        }
                        .padding(.horizontal, AppSpacing.xl)
                    }
                    .padding(.top, AppSpacing.sm)
                    .padding(.bottom, AppSpacing.sm)

                    // Timeline
                    ScrollView {
                        VStack(spacing: AppSpacing.xl) {
                            if groupedPrayers.isEmpty {
                                WarmEmptyState(
                                    icon: emptyIcon,
                                    title: emptyTitle,
                                    subtitle: emptySubtitle
                                )
                                .padding(.top, AppSpacing.xxxl)
                            } else {
                                ForEach(groupedPrayers, id: \.0) { section in
                                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                                        SectionLabel(text: section.0)

                                        VStack(spacing: AppSpacing.sm) {
                                            ForEach(section.1) { prayer in
                                                prayerCard(prayer)
                                            }
                                        }
                                    }
                                }
                            }

                            Spacer().frame(height: 80)
                        }
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, AppSpacing.md)
                    }
                }

                // FAB
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        FloatingActionButton(icon: "plus", action: {
                            showingAddSheet = true
                        }, color: AppColors.plum)
                        .padding(.trailing, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.xl)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAddSheet) {
                AddPrayerView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingPromptSettings) {
                PrayerPromptSettingsView(viewModel: viewModel)
            }
        }
    }

    // MARK: - Filter Pill

    private func filterPill(_ filter: PrayerFilter) -> some View {
        let isSelected = selectedFilter == filter
        let count: Int
        switch filter {
        case .all: count = viewModel.prayers.filter { !$0.isAnswered }.count
        case .withPeople: count = viewModel.prayers.filter { !$0.personIds.isEmpty && !$0.isAnswered }.count
        case .answered: count = viewModel.prayers.filter { $0.isAnswered }.count
        }

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedFilter = filter
            }
        }) {
            HStack(spacing: 4) {
                Text(filter.rawValue)
                    .font(AppTypography.caption)
                if count > 0 {
                    Text("\(count)")
                        .font(AppTypography.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill(isSelected ? Color.white.opacity(0.3) : AppColors.textTertiary.opacity(0.15))
                        )
                }
            }
            .foregroundColor(isSelected ? .white : AppColors.textPrimary)
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? AppColors.plum : AppColors.cardBackground)
                    .shadow(color: isSelected ? AppColors.plum.opacity(0.3) : Color.black.opacity(0.04), radius: isSelected ? 6 : 3, x: 0, y: 2)
            )
        }
    }

    // MARK: - Prayer Card

    private func prayerCard(_ prayer: Prayer) -> some View {
        let linkedPeople = prayer.personIds.compactMap { pid in viewModel.people.first { $0.id == pid } }
        let filledSections = prayer.sections.filter { $0.hasContent }

        return NavigationLink(destination: PrayerDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, prayerId: prayer.id)) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                // Date + notes count
                HStack {
                    Image(systemName: "hands.sparkles")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppColors.plum)

                    if !prayer.notes.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "note.text")
                                .font(.system(size: 10, weight: .medium))
                            Text("\(prayer.notes.count)")
                                .font(AppTypography.caption2)
                        }
                        .foregroundColor(AppColors.textTertiary)
                    }

                    Spacer()

                    Text(prayer.dateCreated, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                }

                // Linked people
                if !linkedPeople.isEmpty {
                    HStack(spacing: AppSpacing.sm) {
                        ForEach(linkedPeople.prefix(3)) { person in
                            HStack(spacing: 6) {
                                PersonAvatar(person: person, size: 24)
                                Text(person.name)
                                    .font(AppTypography.caption)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(AppColors.dustyBlue.opacity(0.10))
                            )
                        }
                        if linkedPeople.count > 3 {
                            Text("+\(linkedPeople.count - 3)")
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.textTertiary)
                        }
                    }
                }

                // Sections with bullet points (preview — first 2 items per section)
                ForEach(filledSections) { section in
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text(section.promptTitle)
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                            .italic()

                        ForEach(Array(section.items.prefix(2))) { item in
                            HStack(alignment: .top, spacing: AppSpacing.sm) {
                                Circle()
                                    .fill(prayer.isAnswered ? AppColors.textTertiary : AppColors.plum.opacity(0.5))
                                    .frame(width: 5, height: 5)
                                    .padding(.top, 7)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.text)
                                        .font(AppTypography.body)
                                        .foregroundColor(prayer.isAnswered ? AppColors.textTertiary : AppColors.textPrimary)
                                        .lineLimit(2)

                                    if !item.notes.isEmpty {
                                        Text("\(item.notes.count) note\(item.notes.count == 1 ? "" : "s")")
                                            .font(AppTypography.caption2)
                                            .foregroundColor(AppColors.plum.opacity(0.6))
                                    }
                                }
                            }
                        }

                        if section.items.count > 2 {
                            Text("+\(section.items.count - 2) more")
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.textTertiary)
                                .padding(.leading, AppSpacing.lg)
                        }
                    }
                }

                // Answered badge
                if prayer.isAnswered {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(AppColors.sage)
                        Text("Answered")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.sage)
                        if !prayer.answeredNote.isEmpty {
                            Text("— \(prayer.answeredNote)")
                                .font(AppTypography.caption)
                                .foregroundColor(AppColors.sage)
                                .lineLimit(1)
                                .italic()
                        }
                    }
                    .padding(.top, AppSpacing.xs)
                }
            }
            .padding(AppSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(AppColors.cardBackground)
                    .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    // MARK: - Empty State

    private var emptyIcon: String {
        switch selectedFilter {
        case .all: return "hands.sparkles"
        case .withPeople: return "person.2"
        case .answered: return "checkmark.seal"
        }
    }

    private var emptyTitle: String {
        switch selectedFilter {
        case .all: return "No prayers yet"
        case .withPeople: return "No prayers for people"
        case .answered: return "No answered prayers"
        }
    }

    private var emptySubtitle: String {
        switch selectedFilter {
        case .all: return "Tap + to jot down what's on your heart"
        case .withPeople: return "Link people when adding a prayer"
        case .answered: return "Answered prayers will appear here"
        }
    }
}

// MARK: - Add Prayer Sheet

struct AddPrayerView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    @State private var sectionItems: [UUID: [String]] = [:]  // promptId -> items
    @State private var currentInputs: [UUID: String] = [:]   // promptId -> current text field
    @State private var selectedPersonIds: [UUID] = []
    @State private var showingPersonPicker = false

    private var selectedPeople: [Person] {
        selectedPersonIds.compactMap { pid in viewModel.people.first { $0.id == pid } }
    }

    private var hasAnyContent: Bool {
        sectionItems.values.contains { !$0.isEmpty }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Prompt sections
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Prayer + Revelation")
                                .font(AppTypography.title)
                                .foregroundColor(AppColors.textPrimary)
                            Text("Pray, repent, listen, and capture any impressions or promptings in one entry.")
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textTertiary)
                        }

                        ForEach(viewModel.prayerPrompts.sorted { $0.sortOrder < $1.sortOrder }) { prompt in
                            promptSection(prompt)
                        }

                        // People (optional)
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionLabel(text: "People (optional)")

                            if !selectedPeople.isEmpty {
                                FlowLayout(spacing: AppSpacing.sm) {
                                    ForEach(selectedPeople) { person in
                                        HStack(spacing: 6) {
                                            PersonAvatar(person: person, size: 24)
                                            Text(person.name)
                                                .font(AppTypography.caption)
                                                .foregroundColor(AppColors.textPrimary)

                                            Button(action: {
                                                selectedPersonIds.removeAll { $0 == person.id }
                                            }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 12))
                                                    .foregroundColor(AppColors.textTertiary)
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule()
                                                .fill(AppColors.dustyBlue.opacity(0.10))
                                        )
                                    }
                                }
                            }

                            Button(action: { showingPersonPicker = true }) {
                                HStack(spacing: AppSpacing.sm) {
                                    Image(systemName: "person.badge.plus")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(AppColors.dustyBlue)
                                    Text(selectedPeople.isEmpty ? "Link people to this prayer" : "Add another person")
                                        .font(AppTypography.callout)
                                        .foregroundColor(AppColors.textSecondary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(AppColors.textTertiary)
                                }
                                .padding(AppSpacing.lg)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(AppColors.cardBackground)
                                        .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
                                )
                            }
                        }

                        // Save button
                        PrimaryButton(
                            title: "Save Prayer + Revelation",
                            icon: "hands.sparkles",
                            color: AppColors.plum,
                            isEnabled: hasAnyContent
                        ) {
                            savePrayer()
                        }
                        .padding(.top, AppSpacing.md)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.lg)
                    .padding(.bottom, AppSpacing.xxxl)
                }
            }
            .navigationTitle("New Prayer + Revelation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            .sheet(isPresented: $showingPersonPicker) {
                PersonPickerForPrayer(viewModel: viewModel, excludeIds: selectedPersonIds) { personId in
                    if !selectedPersonIds.contains(personId) {
                        selectedPersonIds.append(personId)
                    }
                }
            }
        }
    }

    // MARK: - Prompt Section

    private func promptSection(_ prompt: PrayerPrompt) -> some View {
        let items = sectionItems[prompt.id] ?? []
        let currentText = Binding<String>(
            get: { currentInputs[prompt.id] ?? "" },
            set: { currentInputs[prompt.id] = $0 }
        )

        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            // Prompt label
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: prompt.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(AppColors.plum)
                Text(prompt.title)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                    .italic()
            }

            // Existing bullet items
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: AppSpacing.sm) {
                    Circle()
                        .fill(AppColors.plum.opacity(0.5))
                        .frame(width: 5, height: 5)
                        .padding(.top, 7)

                    Text(item)
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer()

                    Button(action: {
                        sectionItems[prompt.id]?.remove(at: index)
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(AppColors.textTertiary)
                    }
                }
                .padding(.leading, AppSpacing.xs)
            }

            // Input field for new item
            HStack(spacing: AppSpacing.sm) {
                TextField("", text: currentText, prompt: Text("Add a thought...").foregroundColor(AppColors.textTertiary))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit {
                        addItem(for: prompt)
                    }

                if !(currentInputs[prompt.id] ?? "").trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: { addItem(for: prompt) }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(AppColors.plum)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppColors.inputBackground)
            )
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }

    // MARK: - Helpers

    private func addItem(for prompt: PrayerPrompt) {
        let text = (currentInputs[prompt.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if sectionItems[prompt.id] == nil {
            sectionItems[prompt.id] = []
        }
        sectionItems[prompt.id]?.append(text)
        currentInputs[prompt.id] = ""
    }

    private func savePrayer() {
        var sections: [PrayerSection] = []
        for prompt in viewModel.prayerPrompts.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let items = sectionItems[prompt.id] ?? []
            if !items.isEmpty {
                sections.append(PrayerSection(promptId: prompt.id, promptTitle: prompt.title, strings: items))
            }
        }
        let prayer = Prayer(sections: sections, personIds: selectedPersonIds)
        viewModel.addPrayer(prayer)
        dismiss()
    }
}

// MARK: - Flow Layout (for people chips)

// MARK: - Item Note Input (compact add-note for a bullet item)

struct ItemNoteInput: View {
    var accentColor: Color
    var onSubmit: (String) -> Void
    @State private var text = ""
    @State private var isExpanded = false

    var body: some View {
        if isExpanded {
            HStack(spacing: AppSpacing.sm) {
                TextField("", text: $text, prompt: Text("Add a note...").foregroundColor(AppColors.textTertiary))
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit { submit() }

                if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: { submit() }) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(accentColor)
                    }
                }

                Button(action: { isExpanded = false; text = "" }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(AppColors.textTertiary)
                }
            }
            .padding(.horizontal, AppSpacing.sm)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(AppColors.inputBackground)
            )
        } else {
            Button(action: { isExpanded = true }) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 9, weight: .semibold))
                    Text("Add note")
                        .font(AppTypography.caption2)
                }
                .foregroundColor(accentColor.opacity(0.6))
            }
        }
    }

    private func submit() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSubmit(trimmed)
        text = ""
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(in: proposal.width ?? 0, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(in: bounds.width, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func layout(in maxWidth: CGFloat, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}

// MARK: - Prayer Prompt Settings

struct PrayerPromptSettingsView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    @State private var newPromptTitle = ""
    @State private var editingPrompt: PrayerPrompt?

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Info
                    Text("Customize the prompts that appear when you add a new prayer. Drag to reorder.")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, AppSpacing.lg)
                        .padding(.bottom, AppSpacing.md)

                    List {
                        ForEach(viewModel.prayerPrompts.sorted { $0.sortOrder < $1.sortOrder }) { prompt in
                            promptRow(prompt)
                                .listRowBackground(AppColors.cardBackground)
                        }
                        .onMove { source, destination in
                            viewModel.movePrayerPrompt(from: source, to: destination)
                        }
                        .onDelete { indexSet in
                            let sorted = viewModel.prayerPrompts.sorted { $0.sortOrder < $1.sortOrder }
                            for index in indexSet {
                                viewModel.deletePrayerPrompt(sorted[index])
                            }
                        }

                        // Add new prompt
                        Section {
                            HStack(spacing: AppSpacing.sm) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(AppColors.plum)

                                TextField("", text: $newPromptTitle, prompt: Text("Add a new prompt...").foregroundColor(AppColors.textTertiary))
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .onSubmit { addPrompt() }

                                if !newPromptTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                                    Button("Add") { addPrompt() }
                                        .font(AppTypography.callout)
                                        .foregroundColor(AppColors.plum)
                                }
                            }
                            .listRowBackground(AppColors.cardBackground)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .environment(\.editMode, .constant(.active))
                }
            }
            .navigationTitle("Prayer Prompts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.plum)
                }
            }
            .sheet(item: $editingPrompt) { prompt in
                EditPromptView(viewModel: viewModel, prompt: prompt)
            }
        }
    }

    private func promptRow(_ prompt: PrayerPrompt) -> some View {
        Button(action: { editingPrompt = prompt }) {
            HStack(spacing: AppSpacing.md) {
                Image(systemName: prompt.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.plum)
                    .frame(width: 28)

                Text(prompt.title)
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)

                Spacer()

                Image(systemName: "pencil")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    private func addPrompt() {
        let title = newPromptTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let maxOrder = viewModel.prayerPrompts.map(\.sortOrder).max() ?? -1
        let prompt = PrayerPrompt(title: title, icon: "sparkle", sortOrder: maxOrder + 1)
        viewModel.addPrayerPrompt(prompt)
        newPromptTitle = ""
    }
}

// MARK: - Edit Prompt

struct EditPromptView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    var prompt: PrayerPrompt
    @State private var title: String = ""
    @State private var selectedIcon: String = ""

    private let iconOptions = [
        "hands.sparkles", "heart.fill", "person.2.fill", "questionmark.bubble",
        "lightbulb.fill", "star.fill", "leaf.fill", "sun.max.fill",
        "book.fill", "sparkle", "flame.fill", "hand.raised.fill",
        "eye.fill", "brain.head.profile", "arrow.up.heart.fill", "globe.americas.fill"
    ]

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionLabel(text: "Prompt Text")

                            TextField("", text: $title, prompt: Text("Enter your prompt...").foregroundColor(AppColors.textTertiary))
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textPrimary)
                                .padding(AppSpacing.md)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.inputBackground)
                                )
                        }

                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            SectionLabel(text: "Icon")

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: AppSpacing.md) {
                                ForEach(iconOptions, id: \.self) { icon in
                                    Button(action: { selectedIcon = icon }) {
                                        Image(systemName: icon)
                                            .font(.system(size: 18, weight: .medium))
                                            .foregroundColor(selectedIcon == icon ? .white : AppColors.plum)
                                            .frame(width: 36, height: 36)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(selectedIcon == icon ? AppColors.plum : AppColors.plum.opacity(0.08))
                                            )
                                    }
                                }
                            }
                        }

                        PrimaryButton(
                            title: "Save",
                            icon: "checkmark",
                            color: AppColors.plum,
                            isEnabled: !title.trimmingCharacters(in: .whitespaces).isEmpty
                        ) {
                            var updated = prompt
                            updated.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                            updated.icon = selectedIcon
                            viewModel.updatePrayerPrompt(updated)
                            dismiss()
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.lg)
                }
            }
            .navigationTitle("Edit Prompt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            .onAppear {
                title = prompt.title
                selectedIcon = prompt.icon
            }
        }
    }
}

// MARK: - Prayer Detail View

struct PrayerDetailView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let prayerId: UUID
    @State private var newNoteText = ""
    @State private var showingAnsweredSheet = false
    @Environment(\.dismiss) var dismiss

    private var prayer: Prayer? {
        viewModel.prayers.first { $0.id == prayerId }
    }

    var body: some View {
        guard let prayer = prayer else {
            return AnyView(
                WarmEmptyState(icon: "questionmark", title: "Prayer not found", subtitle: "")
                    .warmBackground()
            )
        }

        return AnyView(
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        // Header
                        headerSection(prayer)

                        // Linked people
                        peopleSection(prayer)

                        // Sections with full bullet points
                        sectionsContent(prayer)

                        // Notes timeline
                        notesTimeline(prayer)

                        // Add note input
                        if !prayer.isAnswered {
                            addNoteSection(prayer)
                        }

                        // Answered section
                        answeredSection(prayer)

                        // Actions
                        actionsSection(prayer)

                        Spacer().frame(height: AppSpacing.xxxl)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.md)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAnsweredSheet) {
                MarkAnsweredSheet(viewModel: viewModel, prayer: prayer)
            }
        )
    }

    // MARK: - Header

    private func headerSection(_ prayer: Prayer) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Image(systemName: "hands.sparkles")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.plum)

                if prayer.isAnswered {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .medium))
                        Text("Answered")
                            .font(AppTypography.caption)
                    }
                    .foregroundColor(AppColors.sage)
                }

                Spacer()
            }

            Text(prayer.dateCreated, format: .dateTime.weekday(.wide).month(.wide).day().year())
                .font(AppTypography.title3)
                .foregroundColor(AppColors.textPrimary)

            if !prayer.notes.isEmpty {
                Text("\(prayer.notes.count) update\(prayer.notes.count == 1 ? "" : "s")")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    // MARK: - People

    @ViewBuilder
    private func peopleSection(_ prayer: Prayer) -> some View {
        let linkedPeople = prayer.personIds.compactMap { pid in viewModel.people.first { $0.id == pid } }
        if !linkedPeople.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionLabel(text: "Praying For")

                FlowLayout(spacing: AppSpacing.sm) {
                    ForEach(linkedPeople) { person in
                        NavigationLink(destination: PersonDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, person: person)) {
                            HStack(spacing: 6) {
                                PersonAvatar(person: person, size: 28)
                                Text(person.name)
                                    .font(AppTypography.callout)
                                    .foregroundColor(AppColors.textPrimary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(AppColors.dustyBlue.opacity(0.10))
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Sections Content

    private func sectionsContent(_ prayer: Prayer) -> some View {
        let filledSections = prayer.sections.filter { $0.hasContent }

        return VStack(alignment: .leading, spacing: AppSpacing.lg) {
            ForEach(filledSections) { section in
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text(section.promptTitle)
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textSecondary)
                        .italic()

                    ForEach(section.items) { item in
                        journalItemView(prayer: prayer, section: section, item: item, accentColor: AppColors.plum)
                    }
                }
                .padding(AppSpacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppColors.cardBackground)
                        .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
                )
            }
        }
    }

    // MARK: - Journal Item View (expandable bullet with sub-notes)

    @ViewBuilder
    private func journalItemView(prayer: Prayer, section: PrayerSection, item: JournalItem, accentColor: Color) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            // Bullet point
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                Circle()
                    .fill(prayer.isAnswered ? AppColors.textTertiary : accentColor.opacity(0.5))
                    .frame(width: 6, height: 6)
                    .padding(.top, 7)

                Text(item.text)
                    .font(AppTypography.body)
                    .foregroundColor(prayer.isAnswered ? AppColors.textTertiary : AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Sub-notes
            if !item.notes.isEmpty {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    ForEach(item.notes.sorted { $0.dateCreated > $1.dateCreated }) { note in
                        HStack(alignment: .top, spacing: AppSpacing.sm) {
                            Rectangle()
                                .fill(accentColor.opacity(0.2))
                                .frame(width: 2)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(note.dateCreated, format: .dateTime.month(.abbreviated).day())
                                    .font(AppTypography.caption2)
                                    .foregroundColor(AppColors.textTertiary)
                                Text(note.text)
                                    .font(AppTypography.caption)
                                    .foregroundColor(AppColors.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.leading, AppSpacing.lg)
                        .contextMenu {
                            Button(role: .destructive) {
                                viewModel.deleteNoteFromItemInPrayer(prayer, sectionId: section.id, itemId: item.id, noteId: note.id)
                            } label: {
                                Label("Delete Note", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            // Add note to this item
            if !prayer.isAnswered {
                ItemNoteInput(accentColor: accentColor) { text in
                    viewModel.addNoteToItemInPrayer(prayer, sectionId: section.id, itemId: item.id, text: text)
                }
                .padding(.leading, AppSpacing.lg)
            }
        }
    }

    // MARK: - Notes Timeline

    @ViewBuilder
    private func notesTimeline(_ prayer: Prayer) -> some View {
        if !prayer.notes.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionLabel(text: "Updates")

                ForEach(prayer.notes.sorted { $0.dateCreated > $1.dateCreated }) { note in
                    HStack(alignment: .top, spacing: AppSpacing.md) {
                        // Timeline dot + line
                        VStack(spacing: 0) {
                            Circle()
                                .fill(AppColors.plum.opacity(0.4))
                                .frame(width: 8, height: 8)
                        }
                        .padding(.top, 6)

                        VStack(alignment: .leading, spacing: AppSpacing.xs) {
                            Text(note.dateCreated, format: .dateTime.month(.abbreviated).day().year())
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.textTertiary)

                            Text(note.text)
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer()
                    }
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppColors.cardBackground)
                            .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                    )
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.deleteNoteFromPrayer(prayer, noteId: note.id)
                        } label: {
                            Label("Delete Note", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Add Note

    private func addNoteSection(_ prayer: Prayer) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionLabel(text: "Add an Update")

            HStack(spacing: AppSpacing.sm) {
                TextField("", text: $newNoteText, prompt: Text("Still praying, got clarity, heard back...").foregroundColor(AppColors.textTertiary))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit { submitNote(prayer) }

                if !newNoteText.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: { submitNote(prayer) }) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(AppColors.plum)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(AppColors.inputBackground)
            )
        }
    }

    private func submitNote(_ prayer: Prayer) {
        let text = newNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        viewModel.addNoteToPrayer(prayer, text: text)
        newNoteText = ""
    }

    // MARK: - Answered Section

    @ViewBuilder
    private func answeredSection(_ prayer: Prayer) -> some View {
        if prayer.isAnswered {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionLabel(text: "Answered", color: AppColors.sage)

                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    if let date = prayer.answeredDate {
                        Text(date, format: .dateTime.month(.wide).day().year())
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.sage)
                    }

                    if !prayer.answeredNote.isEmpty {
                        Text(prayer.answeredNote)
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(AppSpacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(AppColors.sage.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(AppColors.sage.opacity(0.15), lineWidth: 1)
                        )
                )
            }
        }
    }

    // MARK: - Actions

    private func actionsSection(_ prayer: Prayer) -> some View {
        VStack(spacing: AppSpacing.sm) {
            if !prayer.isAnswered {
                Button(action: { showingAnsweredSheet = true }) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "checkmark.seal")
                            .font(.system(size: 16, weight: .medium))
                        Text("Mark as Answered")
                            .font(AppTypography.headline)
                    }
                    .foregroundColor(AppColors.sage)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(AppColors.sage.opacity(0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(AppColors.sage.opacity(0.2), lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(WarmButtonStyle())
            } else {
                Button(action: { viewModel.reopenPrayer(prayer) }) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 14, weight: .medium))
                        Text("Reopen Prayer")
                            .font(AppTypography.callout)
                    }
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(AppColors.cardBackground)
                            .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
                    )
                }
                .buttonStyle(WarmButtonStyle())
            }

            Button(role: .destructive, action: {
                viewModel.deletePrayer(prayer)
                dismiss()
            }) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .medium))
                    Text("Delete Prayer")
                        .font(AppTypography.callout)
                }
                .foregroundColor(AppColors.error)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(AppColors.error.opacity(0.06))
                )
            }
            .buttonStyle(WarmButtonStyle())
        }
    }
}

// MARK: - Mark Answered Sheet

struct MarkAnsweredSheet: View {
    @ObservedObject var viewModel: NamesViewModel
    let prayer: Prayer
    @Environment(\.dismiss) var dismiss
    @State private var answeredNote = ""

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 32, weight: .light))
                            .foregroundColor(AppColors.sage)

                        Text("How was this prayer answered?")
                            .font(AppTypography.title2)
                            .foregroundColor(AppColors.textPrimary)

                        Text("Optional — you can leave this blank.")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                    }

                    TextEditor(text: $answeredNote)
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 100)
                        .padding(AppSpacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(AppColors.inputBackground)
                        )

                    PrimaryButton(
                        title: "Mark Answered",
                        icon: "checkmark.seal",
                        color: AppColors.sage
                    ) {
                        viewModel.markPrayerAnswered(prayer, note: answeredNote.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }

                    Spacer()
                }
                .padding(.horizontal, AppSpacing.xl)
                .padding(.top, AppSpacing.xl)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }
}

// MARK: - Person Picker for Prayer

struct PersonPickerForPrayer: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    var excludeIds: [UUID] = []
    let onSelect: (UUID) -> Void

    private var filteredPeople: [Person] {
        var base = viewModel.activePeople().filter { !excludeIds.contains($0.id) }
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            base = base.filter { $0.name.lowercased().contains(query) }
        }
        return base.sorted { $0.name < $1.name }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        TextField("", text: $searchText, prompt: Text("Search people...").foregroundColor(AppColors.textTertiary))
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textPrimary)
                            .textFieldStyle(PlainTextFieldStyle())
                    }
                    .padding(.horizontal, AppSpacing.lg)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(AppColors.inputBackground)
                    )
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.md)

                    if filteredPeople.isEmpty {
                        Spacer()
                        WarmEmptyState(
                            icon: "person.slash",
                            title: "No people found",
                            subtitle: "Try a different search"
                        )
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: AppSpacing.sm) {
                                ForEach(filteredPeople) { person in
                                    Button(action: {
                                        onSelect(person.id)
                                        dismiss()
                                    }) {
                                        HStack(spacing: AppSpacing.md) {
                                            PersonAvatar(person: person, size: 40)
                                            Text(person.name)
                                                .font(AppTypography.headline)
                                                .foregroundColor(AppColors.textPrimary)
                                            Spacer()

                                            let prayerCount = viewModel.prayers.filter { $0.personIds.contains(person.id) && !$0.isAnswered }.count
                                            if prayerCount > 0 {
                                                Text("\(prayerCount)")
                                                    .font(AppTypography.caption2)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(AppColors.plum)
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 3)
                                                    .background(
                                                        Circle().fill(AppColors.plum.opacity(0.12))
                                                    )
                                            }
                                        }
                                        .padding(AppSpacing.md)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14)
                                                .fill(AppColors.cardBackground)
                                                .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                                        )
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
            .navigationTitle("Link a Person")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }
}
