import SwiftUI

struct ActionsListView: View {
    @ObservedObject var viewModel: NamesViewModel
    @State private var showingAddProblem = false
    @State private var editingProblem: HighAgencyProblem?
    @State private var searchText = ""
    @State private var selectedFilter: ProblemFilter = .inProgress

    enum ProblemFilter: String, CaseIterable {
        case inProgress = "In Progress"
        case actionReady = "Action Ready"
        case physicsBlocked = "Physics Blocked"
        case resolved = "Resolved"
        case all = "All"
    }

    private var filteredProblems: [HighAgencyProblem] {
        let sorted = viewModel.highAgencyProblems.sorted { a, b in
            if a.status != b.status {
                return a.status == .active
            }
            return a.updatedAt > b.updatedAt
        }

        let byStatus: [HighAgencyProblem]
        switch selectedFilter {
        case .inProgress:
            byStatus = sorted.filter { $0.status == .active && !isPhysicsBlocked($0) && !isActionReady($0) }
        case .actionReady:
            byStatus = sorted.filter { $0.status == .active && isActionReady($0) }
        case .physicsBlocked:
            byStatus = sorted.filter { $0.status == .active && isPhysicsBlocked($0) }
        case .resolved:
            byStatus = sorted.filter { $0.status == .resolved }
        case .all:
            byStatus = sorted
        }

        guard !searchText.isEmpty else { return byStatus }
        let query = searchText.lowercased()
        return byStatus.filter { problem in
            problem.title.lowercased().contains(query) ||
            problem.simpleDefinition.lowercased().contains(query) ||
            problem.makeItWorseList.lowercased().contains(query) ||
            problem.highAgencyResponse.lowercased().contains(query) ||
            problem.firstStep.lowercased().contains(query) ||
            problem.notes.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text("How To Solve Any Problem")
                            .font(AppTypography.largeTitle)
                            .foregroundColor(AppColors.textPrimary)

                        let activeCount = viewModel.highAgencyProblems.filter { $0.status == .active }.count
                        let readyCount = viewModel.highAgencyProblems.filter { $0.status == .active && isActionReady($0) }.count
                        Text("\(activeCount) active • \(readyCount) action-ready")
                            .font(AppTypography.callout)
                            .foregroundColor(AppColors.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.sm)

                    HStack(spacing: AppSpacing.sm) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        TextField("", text: $searchText, prompt: Text("Search problems or steps...").foregroundColor(AppColors.textTertiary))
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

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: AppSpacing.sm) {
                            ForEach(ProblemFilter.allCases, id: \.self) { option in
                                filterPill(option)
                            }
                        }
                        .padding(.horizontal, AppSpacing.xl)
                    }
                    .padding(.top, AppSpacing.sm)
                    .padding(.bottom, AppSpacing.sm)

                    ScrollView {
                        VStack(spacing: AppSpacing.xl) {
                            highAgencyProblemsSection
                            Spacer().frame(height: 80)
                        }
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.top, AppSpacing.md)
                    }
                }

                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        FloatingActionButton(icon: "plus", action: {
                            showingAddProblem = true
                        }, color: AppColors.dustyBlue)
                        .padding(.trailing, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.xl)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAddProblem) {
                HighAgencyProblemEditorView(viewModel: viewModel)
            }
            .sheet(item: $editingProblem) { problem in
                HighAgencyProblemEditorView(viewModel: viewModel, problemToEdit: problem)
            }
        }
    }

    @ViewBuilder
    private var highAgencyProblemsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                SectionLabel(text: "Top Problems", color: AppColors.dustyBlue)
                Spacer()
                Button {
                    showingAddProblem = true
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.dustyBlue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(AppColors.dustyBlue.opacity(0.10)))
                }
                .buttonStyle(WarmButtonStyle())
            }

            WarmCard {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    SectionLabel(text: "Flow", color: AppColors.textTertiary)
                    flowStep("1) Does solving this problem defy the laws of physics?", tint: AppColors.dustyBlue)
                    flowStep("2) Define the problem in simple sentences.", tint: AppColors.amber)
                    flowStep("3) How would I make the problem worse? Avoid this list.", tint: AppColors.amber)
                    flowStep("4) What would I do if I had 10x agency?", tint: AppColors.amber)
                    flowStep("5) How can I take action on this now?", tint: AppColors.sage)
                }
            }

            if filteredProblems.isEmpty {
                WarmCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text(searchText.isEmpty ? "No problems captured yet" : "No matching problems")
                            .font(AppTypography.headline)
                            .foregroundColor(AppColors.textPrimary)
                        Text(searchText.isEmpty ? "Capture a problem and run it through the 5-step flow." : "Try a different search or filter.")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            } else {
                VStack(spacing: AppSpacing.sm) {
                    ForEach(filteredProblems) { problem in
                        highAgencyProblemCard(problem)
                    }
                }
            }
        }
    }

    private func highAgencyProblemCard(_ problem: HighAgencyProblem) -> some View {
        let isResolved = problem.status == .resolved
        let blocked = isPhysicsBlocked(problem) && !isResolved
        let ready = isActionReady(problem) && !isResolved
        let statusColor = isResolved ? AppColors.sage : (blocked ? AppColors.error : (ready ? AppColors.sage : AppColors.dustyBlue))
        let statusLabel = isResolved ? "Resolved" : (blocked ? "Physics Blocked" : (ready ? "Action Ready" : "In Progress"))

        return WarmCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "bolt.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(statusColor)

                    Text(problem.title)
                        .font(AppTypography.headline)
                        .foregroundColor(isResolved ? AppColors.textTertiary : AppColors.textPrimary)
                        .strikethrough(isResolved)
                        .lineLimit(2)

                    Spacer()

                    Text(statusLabel)
                        .font(AppTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(statusColor))
                }

                stepPreview("1) Laws of physics check", content: physicsStepText(problem))

                if !blocked {
                    stepPreview("2) Define in simple sentences", content: problem.simpleDefinition)
                    stepPreview("3) How to make it worse", content: problem.makeItWorseList)
                    stepPreview("4) What would I do if I had 10x agency?", content: problem.highAgencyResponse)
                    stepPreview("5) How can I take action on this now?", content: problem.firstStep)
                    stepPreview("Notes", content: problem.notes)
                }
            }
        }
        .onTapGesture {
            editingProblem = problem
        }
        .contextMenu {
            Button {
                var updated = problem
                updated.status = problem.status == .active ? .resolved : .active
                viewModel.updateHighAgencyProblem(updated)
            } label: {
                Label(problem.status == .active ? "Mark Resolved" : "Mark Active", systemImage: problem.status == .active ? "checkmark.circle" : "arrow.uturn.backward.circle")
            }

            Button(role: .destructive) {
                viewModel.deleteHighAgencyProblem(problem)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func physicsStepText(_ problem: HighAgencyProblem) -> String {
        switch problem.defiesPhysics {
        case .some(true):
            return "Yes - pick another problem."
        case .some(false):
            return "No - continue through steps 2-5."
        case .none:
            return "Not answered yet."
        }
    }

    private func isPhysicsBlocked(_ problem: HighAgencyProblem) -> Bool {
        problem.defiesPhysics == true
    }

    private func isActionReady(_ problem: HighAgencyProblem) -> Bool {
        guard !isPhysicsBlocked(problem) else { return false }
        return !problem.firstStep.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private func stepPreview(_ title: String, content: String) -> some View {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(title)
                .font(AppTypography.caption2)
                .foregroundColor(AppColors.textTertiary)
            Text(trimmed.isEmpty ? "Not filled yet." : trimmed)
                .font(AppTypography.caption)
                .foregroundColor(trimmed.isEmpty ? AppColors.textTertiary : AppColors.textSecondary)
                .lineLimit(3)
        }
    }

    private func flowStep(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(AppTypography.caption)
            .foregroundColor(AppColors.textPrimary)
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(tint.opacity(0.14)))
    }

    private func filterPill(_ option: ProblemFilter) -> some View {
        let isSelected = selectedFilter == option
        let count: Int
        switch option {
        case .inProgress:
            count = viewModel.highAgencyProblems.filter { $0.status == .active && !isPhysicsBlocked($0) && !isActionReady($0) }.count
        case .actionReady:
            count = viewModel.highAgencyProblems.filter { $0.status == .active && isActionReady($0) }.count
        case .physicsBlocked:
            count = viewModel.highAgencyProblems.filter { $0.status == .active && isPhysicsBlocked($0) }.count
        case .resolved:
            count = viewModel.highAgencyProblems.filter { $0.status == .resolved }.count
        case .all:
            count = viewModel.highAgencyProblems.count
        }

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selectedFilter = option
            }
        } label: {
            HStack(spacing: 4) {
                Text(option.rawValue)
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
                    .fill(isSelected ? AppColors.dustyBlue : AppColors.cardBackground)
                    .shadow(color: isSelected ? AppColors.dustyBlue.opacity(0.3) : Color.black.opacity(0.04), radius: isSelected ? 6 : 3, x: 0, y: 2)
            )
        }
    }
}

struct HighAgencyProblemEditorView: View {
    @ObservedObject var viewModel: NamesViewModel
    let problemToEdit: HighAgencyProblem?

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var defiesPhysics: Bool?
    @State private var simpleDefinition = ""
    @State private var makeItWorseList = ""
    @State private var highAgencyResponse = ""
    @State private var firstStep = ""
    @State private var notes = ""
    @State private var status: HighAgencyProblemStatus = .active

    init(viewModel: NamesViewModel, problemToEdit: HighAgencyProblem? = nil) {
        self.viewModel = viewModel
        self.problemToEdit = problemToEdit
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.lg) {
                        editorField(
                            title: "Problem",
                            prompt: "Describe the problem you are trying to solve...",
                            text: $title,
                            minHeight: 70
                        )

                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Does solving this problem defy the laws of physics?")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textPrimary)
                            VStack(spacing: AppSpacing.xs) {
                                physicsOptionRow(
                                    title: "Not Sure",
                                    subtitle: "I need to think this through more.",
                                    value: nil
                                )
                                physicsOptionRow(
                                    title: "No",
                                    subtitle: "Great - continue through steps 2 to 5.",
                                    value: false
                                )
                                physicsOptionRow(
                                    title: "Yes",
                                    subtitle: "Pick another problem.",
                                    value: true
                                )
                            }
                        }
                        .padding(AppSpacing.lg)
                        .background(RoundedRectangle(cornerRadius: 16).fill(AppColors.cardBackground))

                        if defiesPhysics == true {
                            WarmCard {
                                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                    Text("Pick another problem")
                                        .font(AppTypography.headline)
                                        .foregroundColor(AppColors.error)
                                    Text("This flow says to stop and choose a different problem when the answer is yes.")
                                        .font(AppTypography.caption)
                                        .foregroundColor(AppColors.textSecondary)
                                }
                            }
                        } else {
                            editorField(
                                title: "Define the problem in simple sentences",
                                prompt: "Clear and concrete wording only...",
                                text: Binding(
                                    get: { simpleDefinition },
                                    set: { newValue in
                                        simpleDefinition = autoBulletText(newValue, previousValue: simpleDefinition)
                                    }
                                ),
                                minHeight: 100
                            )

                            editorField(
                                title: "How would I make this problem worse? (Avoid this list)",
                                prompt: "List mistakes or behaviors that make this worse...",
                                text: Binding(
                                    get: { makeItWorseList },
                                    set: { newValue in
                                        makeItWorseList = autoBulletText(newValue, previousValue: makeItWorseList)
                                    }
                                ),
                                minHeight: 100
                            )

                            editorField(
                                title: "What would I do if I had 10x agency?",
                                prompt: "Write the high-agency move clearly and directly...",
                                text: Binding(
                                    get: { highAgencyResponse },
                                    set: { newValue in
                                        highAgencyResponse = autoBulletText(newValue, previousValue: highAgencyResponse)
                                    }
                                ),
                                minHeight: 120
                            )

                            editorField(
                                title: "How can I take action on this now?",
                                prompt: "One action you can execute right now",
                                text: Binding(
                                    get: { firstStep },
                                    set: { newValue in
                                        firstStep = autoBulletText(newValue, previousValue: firstStep)
                                    }
                                ),
                                minHeight: 90
                            )

                            editorField(
                                title: "Notes",
                                prompt: "Anything to remember, obstacles, or follow-ups...",
                                text: Binding(
                                    get: { notes },
                                    set: { notes = $0 }
                                ),
                                minHeight: 90
                            )
                        }

                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text("Status")
                                .font(AppTypography.callout)
                                .foregroundColor(AppColors.textPrimary)

                            VStack(spacing: AppSpacing.xs) {
                                statusOptionRow(
                                    title: "Active",
                                    subtitle: "Still working this problem.",
                                    value: .active,
                                    tint: AppColors.dustyBlue
                                )
                                statusOptionRow(
                                    title: "Resolved",
                                    subtitle: "This problem is solved.",
                                    value: .resolved,
                                    tint: AppColors.sage
                                )
                            }
                        }
                        .padding(AppSpacing.lg)
                        .background(RoundedRectangle(cornerRadius: 16).fill(AppColors.cardBackground))

                        PrimaryButton(
                            title: problemToEdit == nil ? "Save Flow" : "Update Flow",
                            icon: "bolt.fill",
                            color: AppColors.dustyBlue,
                            isEnabled: canSave
                        ) {
                            save()
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.top, AppSpacing.md)
                    .padding(.bottom, AppSpacing.xxxl)
                }
            }
            .navigationTitle(problemToEdit == nil ? "New Flow" : "Edit Flow")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            .onAppear {
                guard let problemToEdit else { return }
                title = problemToEdit.title
                defiesPhysics = problemToEdit.defiesPhysics
                simpleDefinition = problemToEdit.simpleDefinition
                makeItWorseList = problemToEdit.makeItWorseList
                highAgencyResponse = problemToEdit.highAgencyResponse
                firstStep = problemToEdit.firstStep
                notes = problemToEdit.notes
                status = problemToEdit.status
            }
        }
    }

    private func physicsOptionRow(title: String, subtitle: String, value: Bool?) -> some View {
        let isSelected = defiesPhysics == value
        let tint = value == true ? AppColors.error : (value == false ? AppColors.sage : AppColors.dustyBlue)

        return Button {
            defiesPhysics = value
        } label: {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(isSelected ? tint : AppColors.textTertiary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textPrimary)
                    Text(subtitle)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textSecondary)
                }

                Spacer()
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? tint.opacity(0.14) : AppColors.inputBackground.opacity(0.65))
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    private func editorField(title: String, prompt: String, text: Binding<String>, minHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text(title)
                .font(AppTypography.callout)
                .foregroundColor(AppColors.textPrimary)

            ZStack(alignment: .topLeading) {
                if text.wrappedValue.isEmpty {
                    Text(prompt)
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textTertiary)
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.vertical, 14)
                }

                TextEditor(text: text)
                    .font(AppTypography.body)
                    .foregroundColor(AppColors.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, AppSpacing.sm)
                    .padding(.vertical, 6)
            }
            .frame(minHeight: minHeight)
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

    private func statusOptionRow(title: String, subtitle: String, value: HighAgencyProblemStatus, tint: Color) -> some View {
        let isSelected = status == value
        return Button {
            status = value
        } label: {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(isSelected ? tint : AppColors.textTertiary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AppTypography.callout)
                        .foregroundColor(AppColors.textPrimary)
                    Text(subtitle)
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textSecondary)
                }

                Spacer()
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? tint.opacity(0.14) : AppColors.inputBackground.opacity(0.65))
            )
        }
        .buttonStyle(WarmButtonStyle())
    }

    private func autoBulletText(_ text: String, previousValue: String) -> String {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        let previous = previousValue.replacingOccurrences(of: "\r\n", with: "\n")
        guard normalized != previous else { return normalized }

        let previousNewlineCount = previous.filter { $0 == "\n" }.count
        let newNewlineCount = normalized.filter { $0 == "\n" }.count
        let insertedNewline = newNewlineCount > previousNewlineCount

        // Only auto-bullet when creating a new line.
        // For normal edits/backspace, keep exactly what the user typed.
        guard insertedNewline else { return normalized }

        var lines = normalized.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let previousLines = previous.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)

        var firstChangedIndex = previousLines.count
        let sharedCount = min(lines.count, previousLines.count)
        for index in 0..<sharedCount {
            if lines[index] != previousLines[index] {
                firstChangedIndex = index
                break
            }
        }
        guard lines.indices.contains(firstChangedIndex) else { return normalized }

        let lineText = lines[firstChangedIndex]
        if lineText.isEmpty {
            lines[firstChangedIndex] = "• "
        } else if !lineText.hasPrefix("• ") {
            lines[firstChangedIndex] = "• \(lineText)"
        }

        return lines.joined(separator: "\n")
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        if var existing = problemToEdit {
            existing.title = trimmedTitle
            existing.defiesPhysics = defiesPhysics
            existing.simpleDefinition = simpleDefinition.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.makeItWorseList = makeItWorseList.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.highAgencyResponse = highAgencyResponse.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.firstStep = firstStep.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.status = status
            viewModel.updateHighAgencyProblem(existing)
        } else {
            let problem = HighAgencyProblem(
                title: trimmedTitle,
                defiesPhysics: defiesPhysics,
                simpleDefinition: simpleDefinition.trimmingCharacters(in: .whitespacesAndNewlines),
                makeItWorseList: makeItWorseList.trimmingCharacters(in: .whitespacesAndNewlines),
                highAgencyResponse: highAgencyResponse.trimmingCharacters(in: .whitespacesAndNewlines),
                firstStep: firstStep.trimmingCharacters(in: .whitespacesAndNewlines),
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                status: status
            )
            viewModel.addHighAgencyProblem(problem)
        }

        dismiss()
    }
}
