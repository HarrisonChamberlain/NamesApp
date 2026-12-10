//
//  RevelationView.swift
//  Names App
//
//  Personal revelation journal — impressions, scriptures,
//  teachings, and promptings displayed as a timeline.
//

import SwiftUI

struct RevelationView: View {
    @ObservedObject var viewModel: NamesViewModel
    @State private var selectedFilter: RevFilter = .all
    @State private var showingAddSheet = false
    @State private var showingPromptSettings = false

    enum RevFilter: String, CaseIterable {
        case all = "All"
        case answered = "Answers Received"
    }

    private var filteredRevelations: [Revelation] {
        let base: [Revelation]
        switch selectedFilter {
        case .all:
            base = viewModel.revelations.filter { !$0.answerReceived }
        case .answered:
            base = viewModel.revelations.filter { $0.answerReceived }
        }
        return base.sorted { $0.dateCreated > $1.dateCreated }
    }

    private var groupedRevelations: [(String, [Revelation])] {
        let calendar = Calendar.current
        let now = Date()
        var groups: [String: [Revelation]] = [:]
        var order: [String] = []

        for rev in filteredRevelations {
            let key: String
            if calendar.isDateInToday(rev.dateCreated) {
                key = "Today"
            } else if calendar.isDateInYesterday(rev.dateCreated) {
                key = "Yesterday"
            } else if let weekAgo = calendar.date(byAdding: .day, value: -7, to: now),
                      rev.dateCreated > weekAgo {
                key = "This Week"
            } else if let monthAgo = calendar.date(byAdding: .month, value: -1, to: now),
                      rev.dateCreated > monthAgo {
                key = "This Month"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "MMMM yyyy"
                key = formatter.string(from: rev.dateCreated)
            }

            if groups[key] == nil {
                groups[key] = []
                order.append(key)
            }
            groups[key]?.append(rev)
        }

        return order.compactMap { key in
            guard let revs = groups[key] else { return nil }
            return (key, revs)
        }
    }

    private let accentColor = AppColors.dustyBlue

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Revelation")
                                .font(AppTypography.largeTitle)
                                .foregroundColor(AppColors.textPrimary)

                            let activeCount = viewModel.revelations.filter { !$0.answerReceived }.count
                            let answeredCount = viewModel.revelations.filter { $0.answerReceived }.count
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
                            ForEach(RevFilter.allCases, id: \.self) { filter in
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
                            if groupedRevelations.isEmpty {
                                WarmEmptyState(
                                    icon: selectedFilter == .answered ? "checkmark.seal" : "light.beacon.min",
                                    title: selectedFilter == .answered ? "No answers received yet" : "No revelations yet",
                                    subtitle: selectedFilter == .answered ? "Answers will appear here as you receive them" : "Tap + to record an impression or prompting"
                                )
                                .padding(.top, AppSpacing.xxxl)
                            } else {
                                ForEach(groupedRevelations, id: \.0) { section in
                                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                                        SectionLabel(text: section.0)

                                        VStack(spacing: AppSpacing.sm) {
                                            ForEach(section.1) { rev in
                                                revelationCard(rev)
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
                        }, color: accentColor)
                        .padding(.trailing, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.xl)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAddSheet) {
                AddRevelationView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingPromptSettings) {
                RevelationPromptSettingsView(viewModel: viewModel)
            }
        }
    }

    // MARK: - Filter Pill

    private func filterPill(_ filter: RevFilter) -> some View {
        let isSelected = selectedFilter == filter
        let count: Int
        switch filter {
        case .all: count = viewModel.revelations.filter { !$0.answerReceived }.count
        case .answered: count = viewModel.revelations.filter { $0.answerReceived }.count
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
                    .fill(isSelected ? accentColor : AppColors.cardBackground)
                    .shadow(color: isSelected ? accentColor.opacity(0.3) : Color.black.opacity(0.04), radius: isSelected ? 6 : 3, x: 0, y: 2)
            )
        }
    }

    // MARK: - Card

    private func revelationCard(_ rev: Revelation) -> some View {
        let filledSections = rev.sections.filter { $0.hasContent }

        return NavigationLink(destination: RevelationDetailView(viewModel: viewModel, revelationId: rev.id)) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                // Date + notes count
                HStack {
                    Image(systemName: "light.beacon.min")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(accentColor)

                    if !rev.notes.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "note.text")
                                .font(.system(size: 10, weight: .medium))
                            Text("\(rev.notes.count)")
                                .font(AppTypography.caption2)
                        }
                        .foregroundColor(AppColors.textTertiary)
                    }

                    Spacer()

                    Text(rev.dateCreated, style: .date)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary)
                }

                // Sections preview
                ForEach(filledSections) { section in
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text(section.promptTitle)
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                            .italic()

                        ForEach(Array(section.items.prefix(2))) { item in
                            HStack(alignment: .top, spacing: AppSpacing.sm) {
                                Circle()
                                    .fill(rev.answerReceived ? AppColors.textTertiary : accentColor.opacity(0.5))
                                    .frame(width: 5, height: 5)
                                    .padding(.top, 7)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.text)
                                        .font(AppTypography.body)
                                        .foregroundColor(rev.answerReceived ? AppColors.textTertiary : AppColors.textPrimary)
                                        .lineLimit(2)

                                    if !item.notes.isEmpty {
                                        Text("\(item.notes.count) note\(item.notes.count == 1 ? "" : "s")")
                                            .font(AppTypography.caption2)
                                            .foregroundColor(accentColor.opacity(0.6))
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

                // Answer received badge
                if rev.answerReceived {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(AppColors.sage)
                        Text("Answer Received")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.sage)
                        if !rev.answerNote.isEmpty {
                            Text("— \(rev.answerNote)")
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
}

// MARK: - Add Revelation Sheet

struct AddRevelationView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    @State private var sectionItems: [UUID: [String]] = [:]
    @State private var currentInputs: [UUID: String] = [:]

    private let accentColor = AppColors.dustyBlue

    private var hasAnyContent: Bool {
        sectionItems.values.contains { !$0.isEmpty }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        ForEach(viewModel.revelationPrompts.sorted { $0.sortOrder < $1.sortOrder }) { prompt in
                            promptSection(prompt)
                        }

                        PrimaryButton(
                            title: "Save",
                            icon: "light.beacon.min",
                            color: accentColor,
                            isEnabled: hasAnyContent
                        ) {
                            saveRevelation()
                        }
                        .padding(.top, AppSpacing.md)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.lg)
                    .padding(.bottom, AppSpacing.xxxl)
                }
            }
            .navigationTitle("New Revelation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    private func promptSection(_ prompt: RevelationPrompt) -> some View {
        let items = sectionItems[prompt.id] ?? []
        let currentText = Binding<String>(
            get: { currentInputs[prompt.id] ?? "" },
            set: { currentInputs[prompt.id] = $0 }
        )

        return VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: prompt.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(accentColor)
                Text(prompt.title)
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textPrimary)
                    .italic()
            }

            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: AppSpacing.sm) {
                    Circle()
                        .fill(accentColor.opacity(0.5))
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

            HStack(spacing: AppSpacing.sm) {
                TextField("", text: currentText, prompt: Text("Add a thought...").foregroundColor(AppColors.textTertiary))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit { addItem(for: prompt) }

                if !(currentInputs[prompt.id] ?? "").trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: { addItem(for: prompt) }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(accentColor)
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

    private func addItem(for prompt: RevelationPrompt) {
        let text = (currentInputs[prompt.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if sectionItems[prompt.id] == nil {
            sectionItems[prompt.id] = []
        }
        sectionItems[prompt.id]?.append(text)
        currentInputs[prompt.id] = ""
    }

    private func saveRevelation() {
        var sections: [RevelationSection] = []
        for prompt in viewModel.revelationPrompts.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let items = sectionItems[prompt.id] ?? []
            if !items.isEmpty {
                sections.append(RevelationSection(promptId: prompt.id, promptTitle: prompt.title, strings: items))
            }
        }
        let revelation = Revelation(sections: sections)
        viewModel.addRevelation(revelation)
        dismiss()
    }
}

// MARK: - Revelation Detail View

struct RevelationDetailView: View {
    @ObservedObject var viewModel: NamesViewModel
    let revelationId: UUID
    @State private var newNoteText = ""
    @State private var showingAnswerSheet = false
    @Environment(\.dismiss) var dismiss

    private let accentColor = AppColors.dustyBlue

    private var revelation: Revelation? {
        viewModel.revelations.first { $0.id == revelationId }
    }

    var body: some View {
        guard let revelation = revelation else {
            return AnyView(
                WarmEmptyState(icon: "questionmark", title: "Not found", subtitle: "")
                    .warmBackground()
            )
        }

        return AnyView(
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        headerSection(revelation)
                        sectionsContent(revelation)
                        notesTimeline(revelation)

                        if !revelation.answerReceived {
                            addNoteSection(revelation)
                        }

                        answeredSection(revelation)
                        actionsSection(revelation)

                        Spacer().frame(height: AppSpacing.xxxl)
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.md)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAnswerSheet) {
                MarkAnswerReceivedSheet(viewModel: viewModel, revelation: revelation)
            }
        )
    }

    // MARK: - Header

    private func headerSection(_ rev: Revelation) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Image(systemName: "light.beacon.min")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(accentColor)

                if rev.answerReceived {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .medium))
                        Text("Answer Received")
                            .font(AppTypography.caption)
                    }
                    .foregroundColor(AppColors.sage)
                }

                Spacer()
            }

            Text(rev.dateCreated, format: .dateTime.weekday(.wide).month(.wide).day().year())
                .font(AppTypography.title3)
                .foregroundColor(AppColors.textPrimary)

            if !rev.notes.isEmpty {
                Text("\(rev.notes.count) update\(rev.notes.count == 1 ? "" : "s")")
                    .font(AppTypography.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
    }

    // MARK: - Sections

    private func sectionsContent(_ rev: Revelation) -> some View {
        let filledSections = rev.sections.filter { $0.hasContent }

        return VStack(alignment: .leading, spacing: AppSpacing.lg) {
            ForEach(filledSections) { section in
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text(section.promptTitle)
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textSecondary)
                        .italic()

                    ForEach(section.items) { item in
                        revItemView(rev: rev, section: section, item: item)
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

    // MARK: - Revelation Item View (expandable bullet with sub-notes)

    @ViewBuilder
    private func revItemView(rev: Revelation, section: RevelationSection, item: JournalItem) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                Circle()
                    .fill(rev.answerReceived ? AppColors.textTertiary : accentColor.opacity(0.5))
                    .frame(width: 6, height: 6)
                    .padding(.top, 7)

                Text(item.text)
                    .font(AppTypography.body)
                    .foregroundColor(rev.answerReceived ? AppColors.textTertiary : AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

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
                                viewModel.deleteNoteFromItemInRevelation(rev, sectionId: section.id, itemId: item.id, noteId: note.id)
                            } label: {
                                Label("Delete Note", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            if !rev.answerReceived {
                ItemNoteInput(accentColor: accentColor) { text in
                    viewModel.addNoteToItemInRevelation(rev, sectionId: section.id, itemId: item.id, text: text)
                }
                .padding(.leading, AppSpacing.lg)
            }
        }
    }

    // MARK: - Notes Timeline

    @ViewBuilder
    private func notesTimeline(_ rev: Revelation) -> some View {
        if !rev.notes.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionLabel(text: "Updates")

                ForEach(rev.notes.sorted { $0.dateCreated > $1.dateCreated }) { note in
                    HStack(alignment: .top, spacing: AppSpacing.md) {
                        VStack(spacing: 0) {
                            Circle()
                                .fill(accentColor.opacity(0.4))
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
                            viewModel.deleteNoteFromRevelation(rev, noteId: note.id)
                        } label: {
                            Label("Delete Note", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Add Note

    private func addNoteSection(_ rev: Revelation) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionLabel(text: "Add an Update")

            HStack(spacing: AppSpacing.sm) {
                TextField("", text: $newNoteText, prompt: Text("New insight, confirmation, follow-up...").foregroundColor(AppColors.textTertiary))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .textFieldStyle(PlainTextFieldStyle())
                    .onSubmit { submitNote(rev) }

                if !newNoteText.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: { submitNote(rev) }) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(accentColor)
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

    private func submitNote(_ rev: Revelation) {
        let text = newNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        viewModel.addNoteToRevelation(rev, text: text)
        newNoteText = ""
    }

    // MARK: - Answered Section

    @ViewBuilder
    private func answeredSection(_ rev: Revelation) -> some View {
        if rev.answerReceived {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionLabel(text: "Answer Received", color: AppColors.sage)

                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    if let date = rev.answerDate {
                        Text(date, format: .dateTime.month(.wide).day().year())
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.sage)
                    }

                    if !rev.answerNote.isEmpty {
                        Text(rev.answerNote)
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

    private func actionsSection(_ rev: Revelation) -> some View {
        VStack(spacing: AppSpacing.sm) {
            if !rev.answerReceived {
                Button(action: { showingAnswerSheet = true }) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "checkmark.seal")
                            .font(.system(size: 16, weight: .medium))
                        Text("Answer Received")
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
                Button(action: { viewModel.reopenRevelation(rev) }) {
                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 14, weight: .medium))
                        Text("Reopen")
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
                viewModel.deleteRevelation(rev)
                dismiss()
            }) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .medium))
                    Text("Delete")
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

// MARK: - Mark Answer Received Sheet

struct MarkAnswerReceivedSheet: View {
    @ObservedObject var viewModel: NamesViewModel
    let revelation: Revelation
    @Environment(\.dismiss) var dismiss
    @State private var answerNote = ""

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 32, weight: .light))
                            .foregroundColor(AppColors.sage)

                        Text("What answer did you receive?")
                            .font(AppTypography.title2)
                            .foregroundColor(AppColors.textPrimary)

                        Text("Optional — you can leave this blank.")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                    }

                    TextEditor(text: $answerNote)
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
                        title: "Mark Answer Received",
                        icon: "checkmark.seal",
                        color: AppColors.sage
                    ) {
                        viewModel.markAnswerReceived(revelation, note: answerNote.trimmingCharacters(in: .whitespacesAndNewlines))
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

// MARK: - Revelation Prompt Settings

struct RevelationPromptSettingsView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    @State private var newPromptTitle = ""
    @State private var editingPrompt: RevelationPrompt?

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    Text("Customize the prompts that appear when you record a new revelation. Drag to reorder.")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, AppSpacing.lg)
                        .padding(.bottom, AppSpacing.md)

                    List {
                        ForEach(viewModel.revelationPrompts.sorted { $0.sortOrder < $1.sortOrder }) { prompt in
                            promptRow(prompt)
                                .listRowBackground(AppColors.cardBackground)
                        }
                        .onMove { source, destination in
                            viewModel.moveRevelationPrompt(from: source, to: destination)
                        }
                        .onDelete { indexSet in
                            let sorted = viewModel.revelationPrompts.sorted { $0.sortOrder < $1.sortOrder }
                            for index in indexSet {
                                viewModel.deleteRevelationPrompt(sorted[index])
                            }
                        }

                        Section {
                            HStack(spacing: AppSpacing.sm) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(AppColors.dustyBlue)

                                TextField("", text: $newPromptTitle, prompt: Text("Add a new prompt...").foregroundColor(AppColors.textTertiary))
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .onSubmit { addPrompt() }

                                if !newPromptTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                                    Button("Add") { addPrompt() }
                                        .font(AppTypography.callout)
                                        .foregroundColor(AppColors.dustyBlue)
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
            .navigationTitle("Revelation Prompts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.dustyBlue)
                }
            }
            .sheet(item: $editingPrompt) { prompt in
                EditRevelationPromptView(viewModel: viewModel, prompt: prompt)
            }
        }
    }

    private func promptRow(_ prompt: RevelationPrompt) -> some View {
        Button(action: { editingPrompt = prompt }) {
            HStack(spacing: AppSpacing.md) {
                Image(systemName: prompt.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.dustyBlue)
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
        let maxOrder = viewModel.revelationPrompts.map(\.sortOrder).max() ?? -1
        let prompt = RevelationPrompt(title: title, icon: "sparkle", sortOrder: maxOrder + 1)
        viewModel.addRevelationPrompt(prompt)
        newPromptTitle = ""
    }
}

// MARK: - Edit Revelation Prompt

struct EditRevelationPromptView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    var prompt: RevelationPrompt
    @State private var title: String = ""
    @State private var selectedIcon: String = ""

    private let iconOptions = [
        "light.beacon.min", "book.fill", "lightbulb.fill", "arrow.right.circle",
        "sparkle", "eye.fill", "brain.head.profile", "sun.max.fill",
        "star.fill", "flame.fill", "leaf.fill", "hand.raised.fill",
        "questionmark.bubble", "heart.fill", "globe.americas.fill", "hands.sparkles"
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
                                            .foregroundColor(selectedIcon == icon ? .white : AppColors.dustyBlue)
                                            .frame(width: 36, height: 36)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(selectedIcon == icon ? AppColors.dustyBlue : AppColors.dustyBlue.opacity(0.08))
                                            )
                                    }
                                }
                            }
                        }

                        PrimaryButton(
                            title: "Save",
                            icon: "checkmark",
                            color: AppColors.dustyBlue,
                            isEnabled: !title.trimmingCharacters(in: .whitespaces).isEmpty
                        ) {
                            var updated = prompt
                            updated.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                            updated.icon = selectedIcon
                            viewModel.updateRevelationPrompt(updated)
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
