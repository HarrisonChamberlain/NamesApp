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
    
    // Build the active deck based on selected category
    private func buildActiveDeck() -> [Person] {
        let filtered: [Person]
        
        switch selectedCategory {
        case .all:
            // All cards with spaced repetition ordering
            let due = peopleWithPhotos.filter { person in
                let review = reviewManager.getReview(for: person.id)
                return review.isDue
            }
            
            let new = peopleWithPhotos.filter { person in
                let review = reviewManager.getReview(for: person.id)
                return review.reviewCount == 0
            }
            
            let notDue = peopleWithPhotos.filter { person in
                let review = reviewManager.getReview(for: person.id)
                return !review.isDue && review.reviewCount > 0
            }
            
            filtered = due.shuffled() + new.shuffled() + notDue.shuffled()
            
        case .unknown:
            // Only unknown cards
            filtered = peopleWithPhotos.filter { unknownPersonIds.contains($0.id) }
            
        case .known:
            // Only known cards
            filtered = peopleWithPhotos.filter { knownPersonIds.contains($0.id) }
        }
        
        return filtered.shuffled()
    }
    
    private var unknownCount: Int {
        unknownPersonIds.count
    }
    
    private var knownCount: Int {
        knownPersonIds.count
    }
    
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
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Progress and stats header
                progressHeader
                
                // Flashcard area
                Spacer()
                
                if let person = currentPerson {
                    flashcardStack(for: person)
                        .padding(.horizontal, 20)
                } else {
                    emptyStateView
                }
                
                Spacer()
                
                // Action buttons (only when flipped)
                if isFlipped {
                    actionButtons
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                
                // Navigation controls
                navigationControls
                    .padding(.bottom, 40)
                    .padding(.horizontal, 20)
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
                }
            }
            
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Done") {
                    dismiss()
                }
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
        VStack(spacing: 16) {
            // Category selector buttons
            HStack(spacing: 12) {
                ForEach(CardCategory.allCases, id: \.self) { category in
                    categoryButton(for: category)
                }
                
                Spacer()
                
                // Shuffle button
                Button {
                    shuffleDeck()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.blue)
                        .frame(width: 44, height: 44)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }
            }
            .padding(.horizontal, 20)
            
            // Progress info
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(currentIndex + 1) of \(activeDeck.count)")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 12) {
                        if selectedCategory == .all {
                            Label("\(stats.due) Due", systemImage: "clock.fill")
                                .font(.caption)
                                .foregroundColor(.orange)
                            
                            Label("\(stats.new) New", systemImage: "sparkles")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                        
                        if unknownCount > 0 {
                            Label("\(unknownCount) Unknown", systemImage: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        
                        if knownCount > 0 {
                            Label("\(knownCount) Known", systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                }
                
                Spacer()
                
                if let review = currentReview, review.reviewCount > 0 {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Accuracy")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text("\(Int(review.accuracy * 100))%")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(review.accuracy >= 0.8 ? .green : review.accuracy >= 0.5 ? .orange : .red)
                    }
                }
            }
            .padding(.horizontal, 20)
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 6)
                        .cornerRadius(3)
                    
                    Rectangle()
                        .fill(progressColor)
                        .frame(width: geometry.size.width * progress, height: 6)
                        .cornerRadius(3)
                        .animation(.linear(duration: 0.2), value: progress)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 20)
        }
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
    
    private func categoryButton(for category: CardCategory) -> some View {
        let color: Color
        let icon: String
        
        switch category {
        case .all:
            color = .blue
            icon = "list.bullet"
        case .unknown:
            color = .red
            icon = "xmark.circle.fill"
        case .known:
            color = .green
            icon = "checkmark.circle.fill"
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
                // "All" button keeps text
                HStack(spacing: 6) {
                    Image(systemName: icon)
                    Text(category.rawValue)
                }
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(selectedCategory == category ? .white : color)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(selectedCategory == category ? color : color.opacity(0.1))
                .cornerRadius(8)
            } else {
                // Unknown and Known are icon-only
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(selectedCategory == category ? .white : color)
                    .frame(width: 44, height: 44)
                    .background(selectedCategory == category ? color : color.opacity(0.1))
                    .cornerRadius(8)
            }
        }
    }
    
    private var progress: CGFloat {
        guard !activeDeck.isEmpty else { return 0 }
        return CGFloat(currentIndex + 1) / CGFloat(activeDeck.count)
    }
    
    private var progressColor: Color {
        guard let review = currentReview else { return .blue }
        if review.reviewCount == 0 { return .blue }
        return review.accuracy >= 0.8 ? .green : review.accuracy >= 0.5 ? .orange : .red
    }
    
    // MARK: - Flashcard Stack
    
    @ViewBuilder
    private func flashcardStack(for person: Person) -> some View {
        ZStack {
            // Shadow card (for depth effect)
            if activeDeck.count > 1 {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.black.opacity(0.1))
                    .frame(width: 320, height: 420)
                    .offset(x: 4, y: 4)
                    .opacity(0.3)
            }
            
            // Main flashcard
            flashcard(for: person)
                .offset(dragOffset)
                .rotationEffect(.degrees(dragRotation))
                .gesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { value in
                            if !isFlipped { return }
                            
                            dragOffset = value.translation
                            dragRotation = Double(value.translation.width / 10)
                        }
                        .onEnded { value in
                            if !isFlipped { return }
                            
                            let threshold: CGFloat = 100
                            
                            // Swipe right (correct)
                            if value.translation.width > threshold {
                                markAsKnown()
                            }
                            // Swipe left (incorrect)
                            else if value.translation.width < -threshold {
                                markAsUnknown()
                            }
                            // Swipe up (also correct)
                            else if value.translation.height < -threshold {
                                markAsKnown()
                            }
                            // Swipe down (also incorrect)
                            else if value.translation.height > threshold {
                                markAsUnknown()
                            }
                            // Return to center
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
                // 3D Flip Effect
                // Front (Photo)
                cardFront(for: person)
                    .opacity(isFlipped ? 0 : 1)
                    .rotation3DEffect(
                        .degrees(isFlipped ? -180 : 0),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.5
                    )
                
                // Back (Name)
                cardBack(for: person)
                    .opacity(isFlipped ? 1 : 0)
                    .rotation3DEffect(
                        .degrees(isFlipped ? 0 : 180),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.5
                    )
            }
            .frame(width: 320, height: 420)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(isFlipped ? "Card showing name: \(person.name)" : "Card showing photo")
        .accessibilityHint(isFlipped ? "Double tap to flip back" : "Double tap to reveal name")
    }
    
    private func cardFront(for person: Person) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
            
            VStack {
                if let photoFileName = person.photoFileName,
                   let image = ImageManager.shared.loadImage(fileName: photoFileName) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 300, height: 400)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 120, height: 120)
                            .foregroundColor(.gray.opacity(0.5))
                        
                        Text("No Photo")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }
    
    private func cardBack(for person: Person) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [Color.blue, Color.blue.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
            
            VStack(spacing: 20) {
                Spacer()
                
                Text(person.name)
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .minimumScaleFactor(0.7)
                    .lineLimit(3)
                
                if let groupId = person.groupId,
                   let personGroup = groupsViewModel.getGroup(by: groupId) {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(colorForGroup(personGroup))
                            .frame(width: 14, height: 14)
                        Text(personGroup.name)
                            .font(.title3)
                            .fontWeight(.medium)
                            .foregroundColor(.white.opacity(0.95))
                    }
                    .padding(.top, 8)
                }
                
                if let review = currentReview, review.reviewCount > 0 {
                    VStack(spacing: 4) {
                        Text("Reviewed \(review.reviewCount) time\(review.reviewCount == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                        
                        if let nextReview = review.nextReviewDate {
                            Text("Next: \(formatDate(nextReview))")
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    .padding(.top, 8)
                }
                
                Spacer()
            }
        }
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        HStack(spacing: 16) {
            Button(action: markAsUnknown) {
                VStack(spacing: 10) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 44))
                    Text("Don't Know")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [Color.red, Color.red.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: .red.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .accessibilityLabel("Mark as don't know")
            .accessibilityHint("Swipe left or down, or tap this button")
            
            Button(action: markAsKnown) {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 44))
                    Text("I Know It")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [Color.green, Color.green.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: .green.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .accessibilityLabel("Mark as known")
            .accessibilityHint("Swipe right or up, or tap this button")
        }
    }
    
    // MARK: - Navigation Controls
    
    private var navigationControls: some View {
        HStack(spacing: 24) {
            Button(action: previousCard) {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(currentIndex > 0 ? .blue : .gray.opacity(0.3))
            }
            .disabled(currentIndex <= 0)
            .accessibilityLabel("Previous card")
            
            Spacer()
            
            if !isFlipped {
                VStack(spacing: 4) {
                    Text("Tap to flip")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Swipe when flipped")
                        .font(.caption2)
                        .foregroundColor(.secondary.opacity(0.7))
                }
            } else {
                if let review = currentReview {
                    HStack(spacing: 8) {
                        if review.reviewCount == 0 {
                            Label("New", systemImage: "sparkles")
                                .font(.caption)
                                .foregroundColor(.blue)
                        } else if review.isDue {
                            Label("Due", systemImage: "clock.fill")
                                .font(.caption)
                                .foregroundColor(.orange)
                        } else {
                            Label("Reviewed", systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                }
            }
            
            Spacer()
            
            Button(action: nextCard) {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(currentIndex < activeDeck.count - 1 ? .blue : .gray.opacity(0.3))
            }
            .disabled(currentIndex >= activeDeck.count - 1)
            .accessibilityLabel("Next card")
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 70))
                .foregroundColor(.gray.opacity(0.5))
            
            Text("No Photos Available")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("Add photos to people in this group to create flashcards")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Completion View
    
    private var completionView: some View {
        NavigationView {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.green)
                
                Text("Great Job!")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("You've reviewed all due cards")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                VStack(spacing: 16) {
                    StatRow(label: "Total Cards", value: "\(stats.total)")
                    StatRow(label: "Due Cards", value: "\(stats.due)")
                    StatRow(label: "New Cards", value: "\(stats.new)")
                    if stats.accuracy > 0 {
                        StatRow(label: "Overall Accuracy", value: "\(Int(stats.accuracy * 100))%")
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
                
                Button("Continue Studying") {
                    showCompletion = false
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
            .navigationTitle("Session Complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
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
        
        peopleWithPhotos = allPeople.filter { $0.photoFileName != nil }
        activeDeck = buildActiveDeck()
        
        if currentIndex >= activeDeck.count {
            currentIndex = 0
        }
    }
    
    private func markAsKnown() {
        guard let person = currentPerson else { return }
        
        hapticFeedback(style: .medium)
        reviewManager.markCorrect(for: person.id)
        
        // Store the next person's ID before rebuilding (if exists)
        let nextPersonId: UUID? = (currentIndex + 1 < activeDeck.count) ? activeDeck[currentIndex + 1].id : nil
        
        // Update tracking sets
        unknownPersonIds.remove(person.id)
        knownPersonIds.insert(person.id)
        
        // Reset drag state
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            dragOffset = .zero
            dragRotation = 0
        }
        
        // If viewing unknown category and no more unknown cards, switch to all
        if selectedCategory == .unknown && unknownPersonIds.isEmpty {
            selectedCategory = .all
        }
        
        // Rebuild deck since review status changed
        let newDeck = buildActiveDeck()
        
        // Find the next person in the new deck, or move to next index
        let targetIndex: Int
        if let nextId = nextPersonId, let newIndex = newDeck.firstIndex(where: { $0.id == nextId }) {
            // Found the next person in the new deck
            targetIndex = newIndex
        } else if currentIndex + 1 < newDeck.count {
            // Next person not found, but we can just increment
            targetIndex = currentIndex + 1
        } else if newDeck.count > 0 {
            // At the end, loop to start
            targetIndex = 0
        } else {
            // No cards left
            targetIndex = 0
        }
        
        // Update everything in one animation block to prevent flashing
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
        
        // Store the next person's ID before rebuilding (if exists)
        let nextPersonId: UUID? = (currentIndex + 1 < activeDeck.count) ? activeDeck[currentIndex + 1].id : nil
        
        // Update tracking sets
        knownPersonIds.remove(person.id)
        unknownPersonIds.insert(person.id)
        
        // Reset drag state
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            dragOffset = .zero
            dragRotation = 0
        }
        
        // If viewing known category and no more known cards, switch to all
        if selectedCategory == .known && knownPersonIds.isEmpty {
            selectedCategory = .all
        }
        
        // Rebuild deck since review status changed
        let newDeck = buildActiveDeck()
        
        // Find the next person in the new deck, or move to next index
        let targetIndex: Int
        if let nextId = nextPersonId, let newIndex = newDeck.firstIndex(where: { $0.id == nextId }) {
            // Found the next person in the new deck
            targetIndex = newIndex
        } else if currentIndex + 1 < newDeck.count {
            // Next person not found, but we can just increment
            targetIndex = currentIndex + 1
        } else if newDeck.count > 0 {
            // At the end, loop to start
            targetIndex = 0
        } else {
            // No cards left
            targetIndex = 0
        }
        
        // Update everything in one animation block to prevent flashing
        withAnimation {
            isFlipped = false
            activeDeck = newDeck
            currentIndex = targetIndex
        }
    }
    
    private func nextCard() {
        // Check if we've completed all due cards
        let deck = activeDeck
        let startIndex = min(currentIndex + 1, deck.count)
        let remainingDue = Array(deck[startIndex..<deck.count]).filter { person in
            reviewManager.getReview(for: person.id).isDue
        }
        
        if currentIndex >= activeDeck.count - 1 {
            if remainingDue.isEmpty && stats.due == 0 {
                // All due cards completed
                showCompletion = true
            } else {
                // Loop back to start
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
            withAnimation {
                currentIndex += 1
            }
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
            withAnimation {
                currentIndex -= 1
            }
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
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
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
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

// MARK: - Stat Row Helper

struct StatRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
    }
}
