//
//  RoutineView.swift
//  Names App
//
//  Unified timeline for prayer, revelation, and daily routine entries.
//

import SwiftUI

enum RoutineTimelineFilter: String, CaseIterable {
    case all = "All"
    case prayer = "Prayer + Revelation"
    case routine = "Routine"
    case answered = "Answered"
}

enum RoutineTimelineEntry: Identifiable {
    case prayer(Prayer)
    case revelation(Revelation)
    case routine(RoutineEntry)

    var id: String {
        switch self {
        case .prayer(let prayer):
            return "prayer-\(prayer.id)"
        case .revelation(let revelation):
            return "revelation-\(revelation.id)"
        case .routine(let entry):
            return "routine-\(entry.id)"
        }
    }

    var dateCreated: Date {
        switch self {
        case .prayer(let prayer):
            return prayer.dateCreated
        case .revelation(let revelation):
            return revelation.dateCreated
        case .routine(let entry):
            return entry.dateCreated
        }
    }
}

struct RoutineView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    @State private var selectedFilter: RoutineTimelineFilter = .all
    @State private var showingAddPrayer = false
    @State private var showingAddRoutine = false
    @State private var selectedRoutineKind: RoutineEntryKind = .morningAlignment

    private var filteredEntries: [RoutineTimelineEntry] {
        var entries: [RoutineTimelineEntry] = []

        switch selectedFilter {
        case .all:
            entries += viewModel.prayers.map { .prayer($0) }
            entries += viewModel.revelations.map { .revelation($0) }
            entries += viewModel.routineEntries.map { .routine($0) }
        case .prayer:
            entries += viewModel.prayers.filter { !$0.isAnswered }.map { .prayer($0) }
            entries += viewModel.revelations.filter { !$0.answerReceived }.map { .revelation($0) }
        case .routine:
            entries += viewModel.routineEntries.map { .routine($0) }
        case .answered:
            entries += viewModel.prayers.filter { $0.isAnswered }.map { .prayer($0) }
            entries += viewModel.revelations.filter { $0.answerReceived }.map { .revelation($0) }
        }

        return entries.sorted { $0.dateCreated > $1.dateCreated }
    }

    private var groupedEntries: [(String, [RoutineTimelineEntry])] {
        let calendar = Calendar.current
        let now = Date()
        var groups: [String: [RoutineTimelineEntry]] = [:]
        var order: [String] = []

        for entry in filteredEntries {
            let key: String
            if calendar.isDateInToday(entry.dateCreated) {
                key = "Today"
            } else if calendar.isDateInYesterday(entry.dateCreated) {
                key = "Yesterday"
            } else if let weekAgo = calendar.date(byAdding: .day, value: -7, to: now),
                      entry.dateCreated > weekAgo {
                key = "This Week"
            } else if let monthAgo = calendar.date(byAdding: .month, value: -1, to: now),
                      entry.dateCreated > monthAgo {
                key = "This Month"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "MMMM yyyy"
                key = formatter.string(from: entry.dateCreated)
            }

            if groups[key] == nil {
                groups[key] = []
                order.append(key)
            }
            groups[key]?.append(entry)
        }

        return order.compactMap { key in
            guard let entries = groups[key] else { return nil }
            return (key, entries)
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    header
                    filterBar
                    timeline
                }

                addMenu
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAddPrayer) {
                AddPrayerView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingAddRoutine) {
                AddRoutineEntryView(viewModel: viewModel, kind: selectedRoutineKind)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("Routine")
                    .font(AppTypography.largeTitle)
                    .foregroundColor(AppColors.textPrimary)

                Text("Prayer + revelation, process, and reflection in one timeline")
                    .font(AppTypography.callout)
                    .foregroundColor(AppColors.textTertiary)
            }

            Spacer()
        }
        .padding(.horizontal, AppSpacing.xl)
        .padding(.top, AppSpacing.sm)
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.sm) {
                ForEach(RoutineTimelineFilter.allCases, id: \.self) { filter in
                    filterPill(filter)
                }
            }
            .padding(.horizontal, AppSpacing.xl)
        }
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.sm)
    }

    private var timeline: some View {
        ScrollView {
            VStack(spacing: AppSpacing.xl) {
                todayQuickStart

                if groupedEntries.isEmpty {
                    WarmEmptyState(
                        icon: "sunrise.fill",
                        title: "No routine entries yet",
                        subtitle: "Add a prayer + revelation entry or create a daily routine entry"
                    )
                    .padding(.top, AppSpacing.xxl)
                } else {
                    ForEach(groupedEntries, id: \.0) { section in
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            SectionLabel(text: section.0)

                            VStack(spacing: AppSpacing.sm) {
                                ForEach(section.1) { entry in
                                    timelineCard(entry)
                                }
                            }
                        }
                    }
                }

                Spacer().frame(height: 100)
            }
            .padding(.horizontal, AppSpacing.xl)
            .padding(.top, AppSpacing.md)
        }
    }

    private var todayQuickStart: some View {
        WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                SectionLabel(text: "Today")
                Text("Align, act, and reflect")
                    .font(AppTypography.title3)
                    .foregroundColor(AppColors.textPrimary)

                HStack(spacing: AppSpacing.sm) {
                    quickStartButton(.morningAlignment)
                    prayerQuickStartButton
                    quickStartButton(.eveningReflection)
                }
            }
        }
    }

    private var prayerQuickStartButton: some View {
        Button {
            showingAddPrayer = true
        } label: {
            VStack(spacing: AppSpacing.xs) {
                Image(systemName: "hands.sparkles")
                    .font(.system(size: 16, weight: .semibold))
                Text("Prayer + Revelation")
                    .font(AppTypography.caption2)
                    .multilineTextAlignment(.center)
            }
            .foregroundColor(AppColors.plum)
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppColors.plum.opacity(0.10))
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    private func quickStartButton(_ kind: RoutineEntryKind) -> some View {
        Button {
            selectedRoutineKind = kind
            showingAddRoutine = true
        } label: {
            VStack(spacing: AppSpacing.xs) {
                Image(systemName: kind.icon)
                    .font(.system(size: 16, weight: .semibold))
                Text(kind.title)
                    .font(AppTypography.caption2)
                    .multilineTextAlignment(.center)
            }
            .foregroundColor(color(for: kind))
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(color(for: kind).opacity(0.10))
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    private var addMenu: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Menu {
                    Button {
                        showingAddPrayer = true
                    } label: {
                        Label("Prayer + Revelation", systemImage: "hands.sparkles")
                    }

                    Divider()

                    ForEach(RoutineEntryKind.allCases) { kind in
                        Button {
                            selectedRoutineKind = kind
                            showingAddRoutine = true
                        } label: {
                            Label(kind.title, systemImage: kind.icon)
                        }
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 60)
                        .background(
                            Circle()
                                .fill(AppColors.terracotta)
                                .shadow(color: AppColors.terracotta.opacity(0.35), radius: 12, x: 0, y: 6)
                        )
                }
                .padding(.trailing, AppSpacing.xl)
                .padding(.bottom, AppSpacing.xl)
            }
        }
    }

    private func filterPill(_ filter: RoutineTimelineFilter) -> some View {
        let isSelected = selectedFilter == filter
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedFilter = filter
            }
        } label: {
            Text(filter.rawValue)
                .font(AppTypography.caption)
                .foregroundColor(isSelected ? .white : AppColors.textPrimary)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? AppColors.terracotta : AppColors.cardBackground)
                        .shadow(color: isSelected ? AppColors.terracotta.opacity(0.3) : Color.black.opacity(0.04), radius: isSelected ? 6 : 3, x: 0, y: 2)
                )
        }
    }

    @ViewBuilder
    private func timelineCard(_ entry: RoutineTimelineEntry) -> some View {
        switch entry {
        case .prayer(let prayer):
            NavigationLink(destination: PrayerDetailView(viewModel: viewModel, groupsViewModel: groupsViewModel, prayerId: prayer.id)) {
                prayerCard(prayer)
            }
            .buttonStyle(WarmButtonStyle())
        case .revelation(let revelation):
            NavigationLink(destination: RevelationDetailView(viewModel: viewModel, revelationId: revelation.id)) {
                revelationCard(revelation)
            }
            .buttonStyle(WarmButtonStyle())
        case .routine(let routineEntry):
            NavigationLink(destination: RoutineEntryDetailView(viewModel: viewModel, entry: routineEntry)) {
                routineCard(routineEntry)
            }
            .buttonStyle(WarmButtonStyle())
        }
    }

    private func prayerCard(_ prayer: Prayer) -> some View {
        entryCard(
            icon: "hands.sparkles",
            title: "Prayer + Revelation",
            subtitle: prayer.dateCreated.formatted(date: .abbreviated, time: .omitted),
            color: AppColors.plum,
            status: prayer.isAnswered ? "Answered" : nil,
            lines: prayer.sections.flatMap { section in
                section.items.prefix(2).map { "\(section.promptTitle): \($0.text)" }
            }
        )
    }

    private func revelationCard(_ revelation: Revelation) -> some View {
        entryCard(
            icon: "light.beacon.min",
            title: "Revelation",
            subtitle: revelation.dateCreated.formatted(date: .abbreviated, time: .omitted),
            color: AppColors.dustyBlue,
            status: revelation.answerReceived ? "Answer Received" : nil,
            lines: revelation.sections.flatMap { section in
                section.items.prefix(2).map { "\(section.promptTitle): \($0.text)" }
            }
        )
    }

    private func routineCard(_ entry: RoutineEntry) -> some View {
        entryCard(
            icon: entry.kind.icon,
            title: entry.kind.title,
            subtitle: entry.dateCreated.formatted(date: .abbreviated, time: .omitted),
            color: color(for: entry.kind),
            status: nil,
            lines: entry.responses.prefix(3).map { "\($0.prompt): \($0.text)" }
        )
    }

    private func entryCard(icon: String, title: String, subtitle: String, color: Color, status: String?, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(color)

                Text(title)
                    .font(AppTypography.headline)
                    .foregroundColor(AppColors.textPrimary)

                if let status {
                    Text(status)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.sage)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppColors.sage.opacity(0.10)))
                }

                Spacer()

                Text(subtitle)
                    .font(AppTypography.caption2)
                    .foregroundColor(AppColors.textTertiary)
            }

            if lines.isEmpty {
                Text("No details added yet")
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textTertiary)
            } else {
                ForEach(Array(lines.prefix(3).enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(2)
                }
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

    private func color(for kind: RoutineEntryKind) -> Color {
        switch kind {
        case .morningAlignment:
            return AppColors.terracotta
        case .process:
            return AppColors.sage
        case .eveningReflection:
            return AppColors.dustyBlue
        }
    }
}

struct AddRoutineEntryView: View {
    @ObservedObject var viewModel: NamesViewModel
    @Environment(\.dismiss) var dismiss
    let kind: RoutineEntryKind
    @State private var responses: [String: String] = [:]

    private var hasAnyContent: Bool {
        responses.values.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text(kind.title)
                                .font(AppTypography.title)
                                .foregroundColor(AppColors.textPrimary)
                            Text(helperText)
                                .font(AppTypography.body)
                                .foregroundColor(AppColors.textTertiary)
                        }

                        if kind == .morningAlignment {
                            morningMindsetCard
                        }

                        ForEach(kind.prompts, id: \.self) { prompt in
                            promptField(prompt)
                        }

                        PrimaryButton(
                            title: "Save \(kind.title)",
                            icon: kind.icon,
                            color: color(for: kind),
                            isEnabled: hasAnyContent
                        ) {
                            save()
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.lg)
                    .padding(.bottom, AppSpacing.xxxl)
                }
            }
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    private var helperText: String {
        switch kind {
        case .morningAlignment:
            return "Align with God, expect abundance, release outcomes, and capture what came after prayer."
        case .process:
            return "Check back in with the behaviors you can control."
        case .eveningReflection:
            return "Capture three wins from today and one improvement for tomorrow."
        }
    }

    private var morningMindsetCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            SectionLabel(text: "Mindset Anchor", color: color(for: kind))

            Text("The powerful mindset is to expect abundance in your life while letting go of attachment to needing certain things to happen.")
                .font(AppTypography.body)
                .foregroundColor(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                mindsetLine("I can desire good things without needing them to be okay.")
                mindsetLine("I can give full effort and surrender the result.")
                mindsetLine("I can be present, serve well, and trust God with the outcome.")
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(color(for: kind).opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(color(for: kind).opacity(0.16), lineWidth: 1)
                )
        )
    }

    private func mindsetLine(_ text: String) -> some View {
        HStack(alignment: .top, spacing: AppSpacing.sm) {
            Circle()
                .fill(color(for: kind).opacity(0.45))
                .frame(width: 5, height: 5)
                .padding(.top, 7)
            Text(text)
                .font(AppTypography.caption)
                .foregroundColor(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func promptField(_ prompt: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text(prompt)
                .font(AppTypography.callout)
                .foregroundColor(AppColors.textPrimary)
                .italic()

            if kind == .morningAlignment {
                ZStack(alignment: .topLeading) {
                    if (responses[prompt] ?? "").isEmpty {
                        Text("Add a short response...")
                            .font(AppTypography.body)
                            .foregroundColor(AppColors.textTertiary)
                            .padding(.horizontal, AppSpacing.md)
                            .padding(.vertical, 14)
                    }

                    TextEditor(text: Binding(
                        get: { responses[prompt] ?? "" },
                        set: { newValue in
                            responses[prompt] = formattedResponseText(newValue, previousValue: responses[prompt] ?? "")
                        }
                    ))
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, AppSpacing.sm)
                    .padding(.vertical, 6)
                }
                .frame(minHeight: 84, maxHeight: 160)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.inputBackground)
                )
            } else {
                TextField("", text: Binding(
                    get: { responses[prompt] ?? "" },
                    set: { newValue in
                        responses[prompt] = formattedResponseText(newValue, previousValue: responses[prompt] ?? "")
                    }
                ), prompt: Text("Add a short response...").foregroundColor(AppColors.textTertiary), axis: .vertical)
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .lineLimit(2...5)
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppColors.inputBackground)
                    )
            }
        }
        .padding(AppSpacing.lg)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
        )
    }

    private func formattedResponseText(_ newValue: String, previousValue: String) -> String {
        guard kind == .morningAlignment else { return newValue }
        return autoBulletText(newValue, previousValue: previousValue)
    }

    private func autoBulletText(_ text: String, previousValue: String) -> String {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        guard normalized.contains("\n"), normalized != previousValue else { return normalized }

        let lines = normalized
            .split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .map { index, line -> String in
                let lineText = String(line)
                guard index > 0 else { return lineText }

                if lineText.isEmpty {
                    return "• "
                }

                if lineText.hasPrefix("• ") {
                    return lineText
                }

                return "• \(lineText)"
            }

        return lines.joined(separator: "\n")
    }

    private func save() {
        let routineResponses = kind.prompts.compactMap { prompt -> RoutineResponse? in
            let text = (responses[prompt] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return nil }
            return RoutineResponse(prompt: prompt, text: text)
        }
        viewModel.addRoutineEntry(RoutineEntry(kind: kind, responses: routineResponses))
        dismiss()
    }

    private func color(for kind: RoutineEntryKind) -> Color {
        switch kind {
        case .morningAlignment:
            return AppColors.terracotta
        case .process:
            return AppColors.sage
        case .eveningReflection:
            return AppColors.dustyBlue
        }
    }
}

struct RoutineEntryDetailView: View {
    @ObservedObject var viewModel: NamesViewModel
    let entry: RoutineEntry
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        HStack {
                            Image(systemName: entry.kind.icon)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(color(for: entry.kind))
                            Spacer()
                        }

                        Text(entry.kind.title)
                            .font(AppTypography.title)
                            .foregroundColor(AppColors.textPrimary)

                        Text(entry.dateCreated, format: .dateTime.weekday(.wide).month(.wide).day().year())
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textTertiary)
                    }

                    VStack(alignment: .leading, spacing: AppSpacing.lg) {
                        ForEach(entry.responses) { response in
                            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                Text(response.prompt)
                                    .font(AppTypography.callout)
                                    .foregroundColor(AppColors.textSecondary)
                                    .italic()
                                Text(response.text)
                                    .font(AppTypography.body)
                                    .foregroundColor(AppColors.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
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

                    Button(role: .destructive) {
                        viewModel.deleteRoutineEntry(entry)
                        dismiss()
                    } label: {
                        Text("Delete Entry")
                            .font(AppTypography.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }

                    Spacer().frame(height: AppSpacing.xxxl)
                }
                .padding(.horizontal, AppSpacing.xl)
                .padding(.top, AppSpacing.md)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func color(for kind: RoutineEntryKind) -> Color {
        switch kind {
        case .morningAlignment:
            return AppColors.terracotta
        case .process:
            return AppColors.sage
        case .eveningReflection:
            return AppColors.dustyBlue
        }
    }
}
