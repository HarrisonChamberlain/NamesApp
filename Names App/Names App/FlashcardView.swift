//
//  FlashcardView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI

struct FlashcardView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group?
    @Environment(\.dismiss) var dismiss

    @StateObject private var reviewManager = FlashcardReviewManager()

    enum CardCategory: String, CaseIterable {
        case all = "All"
        case unknown = "Unknown"
        case known = "Known"
    }

    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var peopleWithPhotos: [Person] = []
    @State private var activeDeck: [Person] = []
    @State private var dragOffset: CGSize = .zero
    @State private var dragRotation: Double = 0
    @State private var showCompletion = false
    @State private var selectedCategory: CardCategory = .all
    @State private var unknownPersonIds: Set<UUID> = []
    @State private var knownPersonIds: Set<UUID> = []

    private func buildActiveDeck() -> [Person] {
        let filtered: [Person]

        switch selectedCategory {
        case .all:
            let due = peopleWithPhotos.filter { reviewManager.getReview(for: $0.id).isDue }
            let new = peopleWithPhotos.filter { reviewManager.getReview(for: $0.id).reviewCount == 0 }
            let notDue = peopleWithPhotos.filter {
                let review = reviewManager.getReview(for: $0.id)
                return !review.isDue && review.reviewCount > 0
            }
            filtered = due.shuffled() + new.shuffled() + notDue.shuffled()
        case .unknown:
            filtered = peopleWithPhotos.filter { unknownPersonIds.contains($0.id) }
        case .known:
            filtered = peopleWithPhotos.filter { knownPersonIds.contains($0.id) }
        }

        return filtered.shuffled()
    }

    private var unknownCount: Int { unknownPersonIds.count }
    private var knownCount: Int { knownPersonIds.count }

    private var currentPerson: Person? {
        guard currentIndex >= 0 && currentIndex < activeDeck.count else { return nil }
        return activeDeck[currentIndex]
    }

    private var currentReview: FlashcardReview? {
        guard let person = currentPerson else { return nil }
        return reviewManager.getReview(for: person.id)
    }

    private var stats: (total: Int, due: Int, new: Int, accuracy: Double) {
        let total = peopleWithPhotos.count
        let due = peopleWithPhotos.filter { reviewManager.getReview(for: $0.id).isDue }.count
        let new = peopleWithPhotos.filter { reviewManager.getReview(for: $0.id).reviewCount == 0 }.count
        let allReviews = peopleWithPhotos.compactMap { reviewManager.reviews[$0.id] }
        let totalReviews = allReviews.reduce(0) { $0 + $1.reviewCount }
        let totalCorrect = allReviews.reduce(0) { $0 + $1.correctCount }
        let accuracy = totalReviews > 0 ? Double(totalCorrect) / Double(totalReviews) : 0.0
        return (total, due, new, accuracy)
    }

    var body: some View {
        ZStack {
            AppColors.warmCream.ignoresSafeArea()

            VStack(spacing: 0) {
                progressHeader
                Spacer()

                if let person = currentPerson {
                    flashcardStack(for: person)
                        .padding(.horizontal, AppSpacing.xl)
                } else {
                    emptyStateView
                }

                Spacer()

                if isFlipped {
                    actionButtons
                        .padding(.horizontal, AppSpacing.xl)
                        .padding(.bottom, AppSpacing.lg)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                navigationControls
                    .padding(.bottom, AppSpacing.xxxl)
                    .padding(.horizontal, AppSpacing.xl)
            }
        }
        .navigationTitle(group?.name ?? "All People")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        resetAllProgress()
                    } label: {
                        Label("Reset All Progress", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(AppColors.terracotta)
                }
            }

            ToolbarItem(placement: .navigationBarLeading) {
                Button("Done") { dismiss() }
                    .foregroundColor(AppColors.textSecondary)
            }
        }
        .sheet(isPresented: $showCompletion) {
            completionView
        }
        .onAppear {
            loadPeopleWithPhotos()
        }
    }

    // MARK: - Progress Header

    private var progressHeader: some View {
        VStack(spacing: AppSpacing.lg) {
            // Category buttons
            HStack(spacing: AppSpacing.sm) {
                ForEach(CardCategory.allCases, id: \.self) { category in
                    categoryButton(for: category)
                }

                Spacer()

                Button {
                    shuffleDeck()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(AppColors.terracotta)
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(AppColors.terracottaLight)
                        )
                }
            }
            .padding(.horizontal, AppSpacing.xl)

            // Progress info
            HStack {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text("\(currentIndex + 1) of \(activeDeck.count)")
                        .font(AppTypography.headline)
                        .foregroundColor(AppColors.textPrimary)

                    HStack(spacing: AppSpacing.md) {
                        if selectedCategory == .all {
                            Label("\(stats.due) due", systemImage: "clock")
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.amber)
                            Label("\(stats.new) new", systemImage: "sparkles")
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.dustyBlue)
                        }
                        if unknownCount > 0 {
                            Label("\(unknownCount)", systemImage: "xmark.circle.fill")
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.error)
                        }
                        if knownCount > 0 {
                            Label("\(knownCount)", systemImage: "checkmark.circle.fill")
                                .font(AppTypography.caption2)
                                .foregroundColor(AppColors.sage)
                        }
                    }
                }

                Spacer()

                if let review = currentReview, review.reviewCount > 0 {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Accuracy")
                            .font(AppTypography.caption2)
                            .foregroundColor(AppColors.textTertiary)
                        Text("\(Int(review.accuracy * 100))%")
                            .font(AppTypography.callout)
                            .foregroundColor(review.accuracy >= 0.8 ? AppColors.sage : review.accuracy >= 0.5 ? AppColors.amber : AppColors.error)
                    }
                }
            }
            .padding(.horizontal, AppSpacing.xl)

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(AppColors.textTertiary.opacity(0.15))
                        .frame(height: 5)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(progressColor)
                        .frame(width: geometry.size.width * progress, height: 5)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
            .frame(height: 5)
            .padding(.horizontal, AppSpacing.xl)
        }
        .padding(.top, AppSpacing.lg)
        .padding(.bottom, AppSpacing.md)
    }

    private func categoryButton(for category: CardCategory) -> some View {
        let color: Color
        let icon: String

        switch category {
        case .all: color = AppColors.dustyBlue; icon = "list.bullet"
        case .unknown: color = AppColors.error; icon = "xmark.circle.fill"
        case .known: color = AppColors.sage; icon = "checkmark.circle.fill"
        }

        return Button {
            withAnimation {
                selectedCategory = category
                activeDeck = buildActiveDeck()
                currentIndex = 0
                isFlipped = false
            }
        } label: {
            if category == .all {
                HStack(spacing: 5) {
                    Image(systemName: icon)
                    Text(category.rawValue)
                }
                .font(AppTypography.caption)
                .foregroundColor(selectedCategory == category ? .white : color)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, AppSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(selectedCategory == category ? color : color.opacity(0.10))
                )
            } else {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(selectedCategory == category ? .white : color)
                    .frame(width: 40, height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(selectedCategory == category ? color : color.opacity(0.10))
                    )
            }
        }
    }

    private var progress: CGFloat {
        guard !activeDeck.isEmpty else { return 0 }
        return CGFloat(currentIndex + 1) / CGFloat(activeDeck.count)
    }

    private var progressColor: Color {
        guard let review = currentReview else { return AppColors.dustyBlue }
        if review.reviewCount == 0 { return AppColors.dustyBlue }
        return review.accuracy >= 0.8 ? AppColors.sage : review.accuracy >= 0.5 ? AppColors.amber : AppColors.error
    }

    // MARK: - Flashcard

    @ViewBuilder
    private func flashcardStack(for person: Person) -> some View {
        ZStack {
            if activeDeck.count > 1 {
                RoundedRectangle(cornerRadius: 28)
                    .fill(AppColors.textTertiary.opacity(0.08))
                    .frame(width: 300, height: 400)
                    .offset(x: 3, y: 5)
            }

            flashcard(for: person)
                .offset(dragOffset)
                .rotationEffect(.degrees(dragRotation))
                .gesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { value in
                            if !isFlipped { return }
                            dragOffset = value.translation
                            dragRotation = Double(value.translation.width / 12)
                        }
                        .onEnded { value in
                            if !isFlipped { return }
                            let threshold: CGFloat = 100
                            if value.translation.width > threshold { markAsKnown() }
                            else if value.translation.width < -threshold { markAsUnknown() }
                            else if value.translation.height < -threshold { markAsKnown() }
                            else if value.translation.height > threshold { markAsUnknown() }
                            else {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    dragOffset = .zero
                                    dragRotation = 0
                                }
                            }
                        }
                )
        }
    }

    @ViewBuilder
    private func flashcard(for person: Person) -> some View {
        Button {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                isFlipped.toggle()
                hapticFeedback(style: .light)
            }
        } label: {
            ZStack {
                cardFront(for: person)
                    .opacity(isFlipped ? 0 : 1)
                    .rotation3DEffect(.degrees(isFlipped ? -180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)

                cardBack(for: person)
                    .opacity(isFlipped ? 1 : 0)
                    .rotation3DEffect(.degrees(isFlipped ? 0 : 180), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            }
            .frame(width: 300, height: 400)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(isFlipped ? "Card showing name: \(person.name)" : "Card showing photo")
    }

    private func cardFront(for person: Person) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28)
                .fill(AppColors.cardBackground)
                .shadow(color: Color.black.opacity(0.08), radius: 20, x: 0, y: 10)

            if let photoFileName = person.photoFileName,
               let image = ImageManager.shared.loadImage(fileName: photoFileName) {
                // Has photo — show it
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 280, height: 380)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            } else {
                // No photo — show contextual hints
                VStack(spacing: AppSpacing.xl) {
                    Spacer()

                    // Large initial
                    Text(person.name.prefix(1).uppercased())
                        .font(.system(size: 80, weight: .bold, design: .rounded))
                        .foregroundColor(AppColors.terracotta.opacity(0.2))

                    Text("Who is this?")
                        .font(AppTypography.title2)
                        .foregroundColor(AppColors.textSecondary)

                    // Hint pills
                    VStack(spacing: AppSpacing.sm) {
                        if let groupId = person.groupId,
                           let personGroup = groupsViewModel.getGroup(by: groupId) {
                            hintPill(icon: "folder", text: personGroup.name, color: AppColors.groupColor(for: personGroup.color))
                        }

                        if !person.whereMet.isEmpty {
                            hintPill(icon: "mappin", text: person.whereMet, color: AppColors.terracotta)
                        }

                        if let whenMet = person.whenMet {
                            hintPill(icon: "calendar", text: whenMet, style: .date, color: AppColors.sage)
                        }

                        if person.isFavorite {
                            hintPill(icon: "star.fill", text: "Favorite", color: AppColors.favoriteGold)
                        }
                    }

                    Spacer()

                    Text("Tap to reveal name")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                        .padding(.bottom, AppSpacing.lg)
                }
                .padding(AppSpacing.xl)
            }
        }
    }

    private func hintPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
            Text(text)
                .font(AppTypography.callout)
        }
        .foregroundColor(color)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.sm)
        .background(
            Capsule()
                .fill(color.opacity(0.1))
        )
    }

    private func hintPill(icon: String, text: Date, style: Text.DateStyle, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
            Text(text, style: style)
                .font(AppTypography.callout)
        }
        .foregroundColor(color)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.sm)
        .background(
            Capsule()
                .fill(color.opacity(0.1))
        )
    }

    private func cardBack(for person: Person) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28)
                .fill(
                    LinearGradient(
                        colors: [AppColors.terracotta, AppColors.terracotta.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: AppColors.terracotta.opacity(0.2), radius: 20, x: 0, y: 10)

            VStack(spacing: AppSpacing.xl) {
                Spacer()

                Text(person.name)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .minimumScaleFactor(0.7)
                    .lineLimit(3)

                if let groupId = person.groupId,
                   let personGroup = groupsViewModel.getGroup(by: groupId) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(.white.opacity(0.3))
                            .frame(width: 10, height: 10)
                        Text(personGroup.name)
                            .font(AppTypography.callout)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .padding(.top, AppSpacing.sm)
                }

                if let review = currentReview, review.reviewCount > 0 {
                    VStack(spacing: 3) {
                        Text("Reviewed \(review.reviewCount) time\(review.reviewCount == 1 ? "" : "s")")
                            .font(AppTypography.caption2)
                            .foregroundColor(.white.opacity(0.7))
                        if let nextReview = review.nextReviewDate {
                            Text("Next: \(formatDate(nextReview))")
                                .font(AppTypography.caption2)
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(.top, AppSpacing.sm)
                }

                Spacer()
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: AppSpacing.md) {
            Button(action: markAsUnknown) {
                VStack(spacing: 8) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 36))
                    Text("Don't Know")
                        .font(AppTypography.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.lg)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(colors: [AppColors.error, AppColors.error.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .shadow(color: AppColors.error.opacity(0.2), radius: 8, x: 0, y: 4)
                )
            }
            .buttonStyle(WarmButtonStyle())

            Button(action: markAsKnown) {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 36))
                    Text("I Know It")
                        .font(AppTypography.caption)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, AppSpacing.lg)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(colors: [AppColors.sage, AppColors.sage.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .shadow(color: AppColors.sage.opacity(0.2), radius: 8, x: 0, y: 4)
                )
            }
            .buttonStyle(WarmButtonStyle())
        }
    }

    // MARK: - Navigation

    private var navigationControls: some View {
        HStack(spacing: AppSpacing.xl) {
            Button(action: previousCard) {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(currentIndex > 0 ? AppColors.terracotta : AppColors.textTertiary.opacity(0.2))
            }
            .disabled(currentIndex <= 0)

            Spacer()

            if !isFlipped {
                VStack(spacing: 3) {
                    Text("Tap to flip")
                        .font(AppTypography.caption)
                        .foregroundColor(AppColors.textTertiary)
                    Text("Swipe when flipped")
                        .font(AppTypography.caption2)
                        .foregroundColor(AppColors.textTertiary.opacity(0.7))
                }
            } else {
                if let review = currentReview {
                    if review.reviewCount == 0 {
                        Label("New", systemImage: "sparkles")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.dustyBlue)
                    } else if review.isDue {
                        Label("Due", systemImage: "clock")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.amber)
                    } else {
                        Label("Reviewed", systemImage: "checkmark.circle.fill")
                            .font(AppTypography.caption)
                            .foregroundColor(AppColors.sage)
                    }
                }
            }

            Spacer()

            Button(action: nextCard) {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(currentIndex < activeDeck.count - 1 ? AppColors.terracotta : AppColors.textTertiary.opacity(0.2))
            }
            .disabled(currentIndex >= activeDeck.count - 1)
        }
    }

    // MARK: - Empty & Completion

    private var emptyStateView: some View {
        WarmEmptyState(
            icon: "photo.on.rectangle.angled",
            title: "No Photos Available",
            subtitle: "Add photos to people to create flashcards"
        )
    }

    private var completionView: some View {
        NavigationView {
            ZStack {
                AppColors.warmCream.ignoresSafeArea()

                VStack(spacing: AppSpacing.xxl) {
                    Spacer()

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 72, weight: .light))
                        .foregroundColor(AppColors.sage)

                    Text("Great Job!")
                        .font(AppTypography.largeTitle)
                        .foregroundColor(AppColors.textPrimary)

                    Text("You've reviewed all due cards")
                        .font(AppTypography.body)
                        .foregroundColor(AppColors.textTertiary)

                    WarmCard {
                        VStack(spacing: AppSpacing.md) {
                            StatRow(label: "Total Cards", value: "\(stats.total)")
                            StatRow(label: "Due Cards", value: "\(stats.due)")
                            StatRow(label: "New Cards", value: "\(stats.new)")
                            if stats.accuracy > 0 {
                                StatRow(label: "Overall Accuracy", value: "\(Int(stats.accuracy * 100))%")
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.xl)

                    Spacer()

                    PrimaryButton(title: "Continue Studying", icon: "arrow.right", color: AppColors.sage) {
                        showCompletion = false
                    }
                    .padding(.horizontal, AppSpacing.xl)
                    .padding(.bottom, AppSpacing.xxl)
                }
            }
            .navigationTitle("Session Complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
    }

    // MARK: - Actions

    private func loadPeopleWithPhotos() {
        let allPeople: [Person]
        if let group = group {
            allPeople = viewModel.people(in: group.id)
        } else {
            allPeople = viewModel.allPeople()
        }
        // Include ALL people, not just those with photos
        peopleWithPhotos = allPeople
        activeDeck = buildActiveDeck()
        if currentIndex >= activeDeck.count { currentIndex = 0 }
    }

    private func markAsKnown() {
        guard let person = currentPerson else { return }
        hapticFeedback(style: .medium)
        reviewManager.markCorrect(for: person.id)

        let nextPersonId: UUID? = (currentIndex + 1 < activeDeck.count) ? activeDeck[currentIndex + 1].id : nil
        unknownPersonIds.remove(person.id)
        knownPersonIds.insert(person.id)

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            dragOffset = .zero
            dragRotation = 0
        }

        if selectedCategory == .unknown && unknownPersonIds.isEmpty {
            selectedCategory = .all
        }

        let newDeck = buildActiveDeck()
        let targetIndex: Int
        if let nextId = nextPersonId, let newIndex = newDeck.firstIndex(where: { $0.id == nextId }) {
            targetIndex = newIndex
        } else if currentIndex + 1 < newDeck.count {
            targetIndex = currentIndex + 1
        } else if newDeck.count > 0 {
            targetIndex = 0
        } else {
            targetIndex = 0
        }

        withAnimation {
            isFlipped = false
            activeDeck = newDeck
            currentIndex = targetIndex
        }
    }

    private func markAsUnknown() {
        guard let person = currentPerson else { return }
        hapticFeedback(style: .medium)
        reviewManager.markIncorrect(for: person.id)

        let nextPersonId: UUID? = (currentIndex + 1 < activeDeck.count) ? activeDeck[currentIndex + 1].id : nil
        knownPersonIds.remove(person.id)
        unknownPersonIds.insert(person.id)

        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            dragOffset = .zero
            dragRotation = 0
        }

        if selectedCategory == .known && knownPersonIds.isEmpty {
            selectedCategory = .all
        }

        let newDeck = buildActiveDeck()
        let targetIndex: Int
        if let nextId = nextPersonId, let newIndex = newDeck.firstIndex(where: { $0.id == nextId }) {
            targetIndex = newIndex
        } else if currentIndex + 1 < newDeck.count {
            targetIndex = currentIndex + 1
        } else if newDeck.count > 0 {
            targetIndex = 0
        } else {
            targetIndex = 0
        }

        withAnimation {
            isFlipped = false
            activeDeck = newDeck
            currentIndex = targetIndex
        }
    }

    private func nextCard() {
        let deck = activeDeck
        let startIndex = min(currentIndex + 1, deck.count)
        let remainingDue = Array(deck[startIndex..<deck.count]).filter {
            reviewManager.getReview(for: $0.id).isDue
        }

        if currentIndex >= activeDeck.count - 1 {
            if remainingDue.isEmpty && stats.due == 0 {
                showCompletion = true
            } else {
                withAnimation {
                    isFlipped = false
                    currentIndex = 0
                }
            }
            return
        }

        withAnimation {
            isFlipped = false
            dragOffset = .zero
            dragRotation = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation { currentIndex += 1 }
        }
    }

    private func previousCard() {
        guard currentIndex > 0 else { return }
        hapticFeedback(style: .light)
        withAnimation {
            isFlipped = false
            dragOffset = .zero
            dragRotation = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation { currentIndex -= 1 }
        }
    }

    private func resetAllProgress() {
        reviewManager.resetAll()
        unknownPersonIds.removeAll()
        knownPersonIds.removeAll()
        selectedCategory = .all
        activeDeck = buildActiveDeck()
        currentIndex = 0
        isFlipped = false
        hapticFeedback(style: .medium)
    }

    private func shuffleDeck() {
        withAnimation {
            currentIndex = 0
            isFlipped = false
            activeDeck = buildActiveDeck()
        }
        hapticFeedback(style: .light)
    }

    private func hapticFeedback(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Stat Row

struct StatRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(AppTypography.body)
                .foregroundColor(AppColors.textSecondary)
            Spacer()
            Text(value)
                .font(AppTypography.headline)
                .foregroundColor(AppColors.textPrimary)
        }
    }
}
