//
//  VoiceCaptureSheet.swift
//  Names App
//
//  Created for Voice Add Person feature
//

import SwiftUI
import AVFoundation
import Combine

struct VoiceCaptureSheet: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group?
    
    @Environment(\.dismiss) var dismiss
    
    @StateObject private var recorder = AudioRecorder()
    @State private var permissionDenied = false
    @State private var isTranscribing = false
    @State private var transcript: String?
    @State private var transcriptionError: String?
    @State private var isExtracting = false
    @State private var personCards: [PersonCard] = [] // Changed to array to support multiple people
    @State private var extractionError: String?
    @State private var matchedGroups: [UUID: Group] = [:] // Track matched groups per person
    @State private var selectedGroupIds: [Int: UUID?] = [:] // Track selected groups per person index
    @State private var saveAsOneCard: Bool = false // Option to save as one combined card or separate cards
    
    init(viewModel: NamesViewModel, groupsViewModel: GroupsViewModel, group: Group? = nil) {
        self.viewModel = viewModel
        self.groupsViewModel = groupsViewModel
        self.group = group
    }
    
    private var openAIClient: OpenAIClient? {
        let apiKey = getOpenAIAPIKey()
        guard !apiKey.isEmpty && !apiKey.hasPrefix("YOUR_") else { return nil }
        return OpenAIClient(apiKey: apiKey)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                // Content
                if permissionDenied {
                    permissionDeniedView
                } else if isTranscribing {
                    transcribingView
                } else if isExtracting {
                    extractingView
                } else if let error = transcriptionError {
                    transcriptionErrorView(error: error)
                } else if let error = extractionError, let transcript = transcript {
                    extractionErrorView(error: error, transcript: transcript)
                } else if !personCards.isEmpty, let transcript = transcript {
                    personCardsPreviewView(transcript: transcript)
                } else if let transcript = transcript {
                    transcriptView(transcript: transcript)
                } else {
                    recordingView
                }
            }
            .navigationTitle("Voice Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        recorder.stopRecording()
                        dismiss()
                    }
                }
            }
            .onAppear {
                requestMicrophonePermission()
            }
        }
    }
    
    // MARK: - Views
    
    private var permissionDeniedView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            VStack(spacing: 20) {
                Image(systemName: "mic.slash.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.red)
                    .symbolEffect(.pulse)
                
                VStack(spacing: 12) {
                    Text("Microphone Access Required")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Please enable microphone access in Settings to record voice notes and add people to your list.")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var recordingView: some View {
        VStack(spacing: 0) {
            Spacer()
            
            // Main recording interface
            VStack(spacing: 32) {
                // Recording status indicator
                if recorder.isRecording {
                    VStack(spacing: 24) {
                        // Animated recording circle
                        ZStack {
                            Circle()
                                .fill(Color.red.opacity(0.2))
                                .frame(width: 140, height: 140)
                                .scaleEffect(recorder.isRecording ? 1.1 : 1.0)
                                .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: recorder.isRecording)
                            
                            Circle()
                                .fill(Color.red.opacity(0.3))
                                .frame(width: 120, height: 120)
                                .scaleEffect(recorder.isRecording ? 1.05 : 1.0)
                                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: recorder.isRecording)
                            
                            Image(systemName: "mic.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.white)
                                .frame(width: 100, height: 100)
                                .background(Color.red)
                                .clipShape(Circle())
                                .shadow(color: Color.red.opacity(0.4), radius: 10, x: 0, y: 5)
                        }
                        
                        VStack(spacing: 8) {
                            Text(recorder.formattedTime)
                                .font(.system(size: 56, weight: .bold, design: .monospaced))
                                .foregroundColor(.primary)
                            
                            Text("Recording...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                } else {
                    // Ready to record state
                    VStack(spacing: 24) {
                        Image(systemName: "mic.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                            .symbolEffect(.bounce, value: !recorder.isRecording)
                        
                        VStack(spacing: 8) {
                            Text("Ready to Record")
                                .font(.title2)
                                .fontWeight(.semibold)
                            
                            Text("Tap the button below to start")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            
            Spacer()
            
            // Record/Stop button
            Button {
                if recorder.isRecording {
                    recorder.stopRecording()
                    // Start transcription after stopping
                    if let url = recorder.recordingURL {
                        transcribeAudio(url: url)
                    }
                } else {
                    // Reset states for new recording
                    transcript = nil
                    transcriptionError = nil
                    personCards = []
                    extractionError = nil
                    matchedGroups = [:]
                    selectedGroupIds = [:]
                    saveAsOneCard = false
                    recorder.startRecording()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                        .font(.title3)
                    Text(recorder.isRecording ? "Stop Recording" : "Start Recording")
                        .fontWeight(.semibold)
                        .font(.headline)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    recorder.isRecording ?
                    AnyShapeStyle(LinearGradient(
                        colors: [Color.red, Color.red.opacity(0.8)],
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
                .shadow(color: (recorder.isRecording ? Color.red : Color.blue).opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .disabled(permissionDenied)
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
    }
    
    private var transcribingView: some View {
        VStack(spacing: 0) {
            Spacer()
            
            VStack(spacing: 32) {
                ZStack {
                    Circle()
                        .stroke(Color.blue.opacity(0.2), lineWidth: 8)
                        .frame(width: 120, height: 120)
                    
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(Color.blue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 120, height: 120)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1.5).repeatForever(autoreverses: false), value: isTranscribing)
                    
                    Image(systemName: "waveform")
                        .font(.system(size: 40))
                        .foregroundColor(.blue)
                }
                
                VStack(spacing: 12) {
                    Text("Transcribing Audio")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Converting your voice to text...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var extractingView: some View {
        VStack(spacing: 0) {
            Spacer()
            
            VStack(spacing: 32) {
                ZStack {
                    Circle()
                        .stroke(Color.purple.opacity(0.2), lineWidth: 8)
                        .frame(width: 120, height: 120)
                    
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(Color.purple, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 120, height: 120)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1.5).repeatForever(autoreverses: false), value: isExtracting)
                    
                    Image(systemName: "sparkles")
                        .font(.system(size: 40))
                        .foregroundColor(.purple)
                }
                
                VStack(spacing: 12) {
                    Text("Extracting Information")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Analyzing and structuring the data...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func transcriptionErrorView(error: String) -> some View {
        VStack(spacing: 0) {
            Spacer()
            
            VStack(spacing: 32) {
                VStack(spacing: 24) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 64))
                        .foregroundColor(.red)
                        .symbolEffect(.bounce)
                    
                    VStack(spacing: 12) {
                        Text("Transcription Error")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text(error)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                }
                
                Button {
                    transcriptionError = nil
                    if let url = recorder.recordingURL {
                        transcribeAudio(url: url)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.clockwise")
                        Text("Retry")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.blue)
                    .cornerRadius(12)
                }
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func extractionErrorView(error: String, transcript: String) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                // Error section
                VStack(spacing: 20) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.orange)
                    
                    VStack(spacing: 12) {
                        Text("Extraction Error")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text(error)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                    
                    Button {
                        extractionError = nil
                        extractPersonCard(from: transcript)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.clockwise")
                            Text("Retry Extraction")
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(Color.orange)
                        .cornerRadius(12)
                    }
                }
                .padding(.vertical, 20)
                
                Divider()
                    .padding(.vertical, 8)
                
                // Transcript section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "text.bubble.fill")
                            .foregroundColor(.blue)
                            .font(.title3)
                        Text("Transcript")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    
                    Text(transcript)
                        .font(.body)
                        .foregroundColor(.primary)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemBackground))
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
    }
    
    private func transcriptView(transcript: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "text.bubble.fill")
                            .foregroundColor(.blue)
                            .font(.title3)
                        Text("Transcript")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    Text("Your voice note has been transcribed")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 4)
                
                Text(transcript)
                    .font(.body)
                    .foregroundColor(.primary)
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
    }
    
    private func personCardsPreviewView(transcript: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title3)
                        Text("Review & Save")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    Text("Review the extracted information for \(personCards.count) \(personCards.count == 1 ? "person" : "people") before saving")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
                
                // Save option selector (only show if multiple people)
                if personCards.count > 1 {
                    saveOptionSelector
                }
                
                // Display each person card
                ForEach(Array(personCards.enumerated()), id: \.offset) { index, card in
                    personCardSection(card: card, index: index)
                }
                
                // Transcript section (collapsible)
                DisclosureGroup {
                    Text(transcript)
                        .font(.body)
                        .foregroundColor(.primary)
                        .padding(.top, 12)
                        .padding(.bottom, 4)
                } label: {
                    HStack {
                        Image(systemName: "text.bubble.fill")
                            .foregroundColor(.blue)
                            .font(.body)
                        Text("View Full Transcript")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
                .padding(.top, 4)
                
                // Save Button
                Button {
                    if saveAsOneCard && personCards.count > 1 {
                        saveAsCombinedCard(personCards)
                    } else {
                        saveAllPersonCards(personCards)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                        Text(saveAsOneCard && personCards.count > 1 ? "Save as One Card" : "Save All \(personCards.count) \(personCards.count == 1 ? "Person" : "People")")
                            .fontWeight(.semibold)
                            .font(.headline)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        areAllCardsValid(personCards) ?
                        AnyShapeStyle(LinearGradient(
                            colors: [Color.green, Color.green.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )) :
                        AnyShapeStyle(LinearGradient(
                            colors: [Color.gray, Color.gray.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                    )
                    .cornerRadius(16)
                    .shadow(color: areAllCardsValid(personCards) ? Color.green.opacity(0.3) : Color.clear, radius: 10, x: 0, y: 5)
                }
                .disabled(!areAllCardsValid(personCards))
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
    }
    
    private func personCardSection(card: PersonCard, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Person header with divider
            HStack {
                Text("Person \(index + 1)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
                Spacer()
            }
            
            // Name Card with delete button
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(.blue)
                        .font(.title3)
                    Text("Name")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                HStack(alignment: .center) {
                    Text(card.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    Spacer()
                    
                    // Delete button (only show if more than one card)
                    if personCards.count > 1 {
                        Button {
                            deleteCard(at: index)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.body)
                                .foregroundColor(.red)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
            
            // Group selector for this person
            groupSelectorForPerson(card: card, index: index)
            
            // Where Met
            if let whereMet = card.whereMet, !whereMet.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundColor(.blue)
                            .font(.title3)
                        Text("Where Met")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    Text(whereMet)
                        .font(.body)
                        .foregroundColor(.primary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            
            // When Met
            if let whenMet = card.whenMet, !whenMet.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(.green)
                            .font(.title3)
                        Text("When Met")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    Text(whenMet)
                        .font(.body)
                        .foregroundColor(.primary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            
            // Key Facts
            if !card.keyFacts.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                            .font(.title3)
                        Text("Key Facts")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(card.keyFacts, id: \.self) { fact in
                            HStack(alignment: .top, spacing: 10) {
                                Text("•")
                                    .foregroundColor(.blue)
                                    .fontWeight(.bold)
                                Text(fact)
                                    .font(.body)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            
            // Follow-ups
            if !card.followUps.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "arrow.right.circle.fill")
                            .foregroundColor(.orange)
                            .font(.title3)
                        Text("Follow-ups")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(card.followUps, id: \.self) { followUp in
                            HStack(alignment: .top, spacing: 10) {
                                Text("→")
                                    .foregroundColor(.orange)
                                    .fontWeight(.bold)
                                Text(followUp)
                                    .font(.body)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            
            // Notes
            if !card.notes.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "note.text")
                            .foregroundColor(.purple)
                            .font(.title3)
                        Text("Notes")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    Text(card.notes)
                        .font(.body)
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
        }
        .padding(.bottom, 8)
    }
    
    private func groupSelectorForPerson(card: PersonCard, index: Int) -> some View {
        let matched = matchGroup(from: card.groupName)
        let currentSelection = selectedGroupIds[index] ?? nil
        
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "person.3.fill")
                    .foregroundColor(matched != nil ? colorForGroup(matched!) : (card.groupName != nil && !card.groupName!.isEmpty ? .orange : .gray))
                    .font(.title3)
                Text("Group")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                if matched != nil {
                    Text("Auto-matched")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.15))
                        .cornerRadius(8)
                } else if let groupName = card.groupName, !groupName.isEmpty {
                    Text("No match")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.15))
                        .cornerRadius(8)
                }
            }
            
            Menu {
                Button(action: {
                    selectedGroupIds[index] = nil
                }) {
                    HStack {
                        Text("No Group")
                        if currentSelection == nil {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                ForEach(groupsViewModel.groups) { groupOption in
                    Button(action: {
                        selectedGroupIds[index] = groupOption.id
                    }) {
                        HStack {
                            Circle()
                                .fill(colorForGroup(groupOption))
                                .frame(width: 12, height: 12)
                            Text(groupOption.name)
                            if currentSelection == groupOption.id {
                                Spacer()
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    if let selectedGroupId = currentSelection,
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
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    } else if let matched = matched {
                        Circle()
                            .fill(colorForGroup(matched))
                            .frame(width: 24, height: 24)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: 2)
                            )
                            .shadow(color: colorForGroup(matched).opacity(0.4), radius: 4, x: 0, y: 2)
                        
                        Text(matched.name)
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    } else if let contextGroup = group {
                        Circle()
                            .fill(colorForGroup(contextGroup))
                            .frame(width: 24, height: 24)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: 2)
                            )
                            .shadow(color: colorForGroup(contextGroup).opacity(0.4), radius: 4, x: 0, y: 2)
                        
                        Text(contextGroup.name)
                            .font(.title3)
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
                            .font(.title3)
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
                        .fill(Color.gray.opacity(0.1))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 2)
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
    }
    
    // Old single-person preview view removed - now using personCardsPreviewView for all cases
    
    private var saveOptionSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "square.stack.3d.up")
                    .foregroundColor(.blue)
                    .font(.title3)
                Text("Save Options")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            
            Picker("Save as", selection: $saveAsOneCard) {
                Text("Separate Cards").tag(false)
                Text("One Combined Card").tag(true)
            }
            .pickerStyle(SegmentedPickerStyle())
            
            Text(saveAsOneCard ? "All people will be saved in a single entry with combined information." : "Each person will be saved as a separate entry.")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    // MARK: - Methods
    
    private func requestMicrophonePermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                if !granted {
                    permissionDenied = true
                }
            }
        }
    }
    
    private func transcribeAudio(url: URL) {
        guard let client = openAIClient else {
            transcriptionError = "OpenAI API key not set. Please add your API key in Settings."
            return
        }
        
        isTranscribing = true
        transcriptionError = nil
        transcript = nil
        personCards = []
        extractionError = nil
        saveAsOneCard = false
        
        Task {
            do {
                let transcribedText = try await client.transcribeAudio(fileURL: url)
                await MainActor.run {
                    isTranscribing = false
                    transcript = transcribedText
                    // Automatically start extraction after transcription
                    extractPersonCard(from: transcribedText)
                }
            } catch {
                await MainActor.run {
                    isTranscribing = false
                    transcriptionError = error.localizedDescription
                }
            }
        }
    }
    
    private func extractPersonCard(from transcript: String) {
        guard let client = openAIClient else {
            extractionError = "OpenAI API key not set."
            return
        }
        
        isExtracting = true
        extractionError = nil
        personCards = []
        matchedGroups = [:]
        selectedGroupIds = [:]
        saveAsOneCard = false
        
        Task {
            do {
                let extractedCards = try await client.extractPersonCard(transcript: transcript)
                
                // Match groups for each person
                var groups: [UUID: Group] = [:]
                var groupSelections: [Int: UUID?] = [:]
                
                for (index, card) in extractedCards.enumerated() {
                    let matched = matchGroup(from: card.groupName)
                    // Use a temporary UUID for tracking before we create the Person
                    // We'll use the index as the key instead
                    groupSelections[index] = matched?.id ?? group?.id
                }
                
                await MainActor.run {
                    isExtracting = false
                    personCards = extractedCards
                    matchedGroups = groups
                    selectedGroupIds = groupSelections
                }
            } catch {
                await MainActor.run {
                    isExtracting = false
                    extractionError = error.localizedDescription
                }
            }
        }
    }
    
    private func getOpenAIAPIKey() -> String {
        return OpenAIConfig.getAPIKey()
    }
    
    // MARK: - Group Matching
    
    /// Intelligently matches a group name from the transcript to existing groups
    private func matchGroup(from groupName: String?) -> Group? {
        guard let groupName = groupName?.trimmingCharacters(in: .whitespacesAndNewlines),
              !groupName.isEmpty else {
            return nil
        }
        
        let lowercasedGroupName = groupName.lowercased()
        let availableGroups = groupsViewModel.groups
        
        // First, try exact case-insensitive match
        if let exactMatch = availableGroups.first(where: { $0.name.localizedCaseInsensitiveCompare(groupName) == .orderedSame }) {
            return exactMatch
        }
        
        // Try partial matches (e.g., "methodist church" matches "Church")
        if let partialMatch = availableGroups.first(where: { group in
            let groupLower = group.name.lowercased()
            return lowercasedGroupName.contains(groupLower) || groupLower.contains(lowercasedGroupName)
        }) {
            return partialMatch
        }
        
        // Try fuzzy matching for common group terms
        let commonTerms: [String: String] = [
            "church": "Church",
            "work": "Work",
            "company": "Work",
            "job": "Work",
            "office": "Work",
            "family": "Family",
            "social": "Social",
            "friend": "Social",
            "friends": "Social"
        ]
        
        for (term, defaultGroupName) in commonTerms {
            if lowercasedGroupName.contains(term) {
                if let matched = availableGroups.first(where: { $0.name.localizedCaseInsensitiveCompare(defaultGroupName) == .orderedSame }) {
                    return matched
                }
            }
        }
        
        return nil
    }
    
    // MARK: - Save Logic
    
    private func isSaveButtonEnabled(_ card: PersonCard) -> Bool {
        !card.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func areAllCardsValid(_ cards: [PersonCard]) -> Bool {
        cards.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
    
    private func deleteCard(at index: Int) {
        guard index >= 0 && index < personCards.count else { return }
        guard personCards.count > 1 else { return } // Don't allow deleting the last card
        
        // Remove the card
        personCards.remove(at: index)
        
        // Rebuild selectedGroupIds dictionary with shifted indices
        var newSelectedGroupIds: [Int: UUID?] = [:]
        for (oldIndex, groupId) in selectedGroupIds {
            if oldIndex < index {
                // Keep indices before the deleted one the same
                newSelectedGroupIds[oldIndex] = groupId
            } else if oldIndex > index {
                // Shift indices after the deleted one down by 1
                newSelectedGroupIds[oldIndex - 1] = groupId
            }
            // Skip the deleted index (oldIndex == index)
        }
        selectedGroupIds = newSelectedGroupIds
        
        // If we're down to one card, disable the "save as one card" option
        if personCards.count == 1 {
            saveAsOneCard = false
        }
    }
    
    private func saveAsCombinedCard(_ cards: [PersonCard]) {
        guard !cards.isEmpty else { return }
        
        // Combine all names
        let allNames = cards.compactMap { card -> String? in
            let name = card.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? nil : name
        }
        
        guard !allNames.isEmpty else { return }
        
        // Create combined name (e.g., "John & Sarah" or "John, Sarah & Emma")
        let combinedName: String
        if allNames.count == 1 {
            combinedName = allNames[0]
        } else if allNames.count == 2 {
            combinedName = "\(allNames[0]) & \(allNames[1])"
        } else {
            let last = allNames.last!
            let others = allNames.dropLast().joined(separator: ", ")
            combinedName = "\(others) & \(last)"
        }
        
        // Combine all key facts
        var combinedKeyFacts: [String] = []
        for (index, card) in cards.enumerated() {
            for fact in card.keyFacts {
                let trimmedFact = fact.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedFact.isEmpty {
                    // Prefix with person's name if multiple people
                    if cards.count > 1 {
                        combinedKeyFacts.append("\(card.name): \(trimmedFact)")
                    } else {
                        combinedKeyFacts.append(trimmedFact)
                    }
                }
            }
        }
        
        // Combine all follow-ups
        var combinedFollowUps: [String] = []
        for card in cards {
            for followUp in card.followUps {
                let trimmedFollowUp = followUp.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedFollowUp.isEmpty {
                    combinedFollowUps.append(trimmedFollowUp)
                }
            }
        }
        
        // Combine all notes
        var combinedNotes: [String] = []
        for (index, card) in cards.enumerated() {
            let notes = card.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if !notes.isEmpty {
                if cards.count > 1 {
                    combinedNotes.append("\(card.name):\n\(notes)")
                } else {
                    combinedNotes.append(notes)
                }
            }
        }
        
        // Use first non-empty whereMet/whenMet, or combine if different
        var combinedWhereMet = cards.first?.whereMet ?? ""
        var combinedWhenMet = cards.first?.whenMet ?? ""
        
        // Check if all have the same whereMet/whenMet, otherwise note the differences
        let uniqueWhereMet = Set(cards.compactMap { $0.whereMet?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })
        if uniqueWhereMet.count > 1 {
            combinedWhereMet = uniqueWhereMet.joined(separator: ", ")
        }
        
        let uniqueWhenMet = Set(cards.compactMap { $0.whenMet?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })
        if uniqueWhenMet.count > 1 {
            combinedWhenMet = uniqueWhenMet.joined(separator: ", ")
        }
        
        // Format the combined notes
        var formattedNotes: [String] = []
        
        // Add key facts
        if !combinedKeyFacts.isEmpty {
            formattedNotes.append(combinedKeyFacts.map { "• \($0)" }.joined(separator: "\n"))
        }
        
        // Add follow-ups
        if !combinedFollowUps.isEmpty {
            formattedNotes.append(combinedFollowUps.map { "→ \($0)" }.joined(separator: "\n"))
        }
        
        // Add general notes
        if !combinedNotes.isEmpty {
            formattedNotes.append(combinedNotes.joined(separator: "\n\n"))
        }
        
        let finalNotes = formattedNotes.joined(separator: "\n\n")
        
        // Get group - use first selected group, or first matched group, or context group
        var finalGroupId: UUID? = nil
        for index in 0..<cards.count {
            if let selectedId = selectedGroupIds[index] {
                finalGroupId = selectedId
                break
            }
        }
        
        if finalGroupId == nil {
            for card in cards {
                if let matched = matchGroup(from: card.groupName) {
                    finalGroupId = matched.id
                    break
                }
            }
        }
        
        if finalGroupId == nil {
            finalGroupId = group?.id
        }
        
        // Find existing person by combined name (case-insensitive)
        let existingPerson = viewModel.people.first { person in
            person.name.localizedCaseInsensitiveCompare(combinedName) == .orderedSame
        }
        
        if let person = existingPerson {
            // Update existing person with combined information
            var newNotesContent: [String] = []
            
            if !combinedKeyFacts.isEmpty {
                newNotesContent.append(combinedKeyFacts.map { "• \($0)" }.joined(separator: "\n"))
            }
            
            if !combinedFollowUps.isEmpty {
                newNotesContent.append(combinedFollowUps.map { "→ \($0)" }.joined(separator: "\n"))
            }
            
            if !combinedNotes.isEmpty {
                newNotesContent.append(combinedNotes.joined(separator: "\n\n"))
            }
            
            let formattedNewNotes = newNotesContent.joined(separator: "\n\n")
            
            // Combine with existing notes
            var combinedNotesFinal = person.notes
            if !combinedNotesFinal.isEmpty && !formattedNewNotes.isEmpty {
                combinedNotesFinal += "\n\n"
            }
            combinedNotesFinal += formattedNewNotes
            
            // Update whereMet if provided and not already set
            var updatedWhereMet = person.whereMet
            if updatedWhereMet.isEmpty, !combinedWhereMet.isEmpty {
                updatedWhereMet = combinedWhereMet
            }
            
            // Update the person
            guard let index = viewModel.people.firstIndex(where: { $0.id == person.id }) else { return }
            var updatedPerson = person
            updatedPerson.notes = combinedNotesFinal
            updatedPerson.whereMet = updatedWhereMet
            updatedPerson.groupId = finalGroupId
            updatedPerson.lastContacted = Date()
            
            viewModel.people[index] = updatedPerson
            viewModel.savePeople()
        } else {
            // Create new person with combined information
            let person = Person(
                name: combinedName,
                notes: finalNotes,
                groupId: finalGroupId,
                whereMet: combinedWhereMet,
                lastContacted: Date()
            )
            
            viewModel.people.append(person)
            viewModel.savePeople()
        }
        
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // Dismiss sheet
        dismiss()
    }
    
    private func saveAllPersonCards(_ cards: [PersonCard]) {
        var savedCount = 0
        
        for (index, card) in cards.enumerated() {
            let trimmedName = card.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else { continue }
            
            // Find existing person by name (case-insensitive)
            let existingPerson = viewModel.people.first { person in
                person.name.localizedCaseInsensitiveCompare(trimmedName) == .orderedSame
            }
            
            // Get the selected group for this person
            let selectedGroupId = selectedGroupIds[index] ?? nil
            let matched = matchGroup(from: card.groupName)
            let finalGroupId = selectedGroupId ?? matched?.id ?? group?.id
            
            if let person = existingPerson {
                // Update existing person
                updateExistingPerson(person, with: card, groupId: finalGroupId)
            } else {
                // Create new person
                createNewPerson(from: card, groupId: finalGroupId)
            }
            
            savedCount += 1
        }
        
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // Dismiss sheet
        dismiss()
    }
    
    private func savePersonCard(_ card: PersonCard) {
        let trimmedName = card.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        // Find existing person by name (case-insensitive)
        let existingPerson = viewModel.people.first { person in
            person.name.localizedCaseInsensitiveCompare(trimmedName) == .orderedSame
        }
        
        // Get the group ID for this single card
        let matched = matchGroup(from: card.groupName)
        let finalGroupId = matched?.id ?? group?.id
        
        if let person = existingPerson {
            // Update existing person
            updateExistingPerson(person, with: card, groupId: finalGroupId)
        } else {
            // Create new person
            createNewPerson(from: card, groupId: finalGroupId)
        }
        
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // Dismiss sheet
        dismiss()
    }
    
    private func updateExistingPerson(_ person: Person, with card: PersonCard, groupId: UUID? = nil) {
        // Format new notes content
        var newNotesContent: [String] = []
        
        // Add key facts as bullets
        for fact in card.keyFacts {
            if !fact.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                newNotesContent.append("• \(fact)")
            }
        }
        
        // Add follow-ups with a different prefix
        for followUp in card.followUps {
            if !followUp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                newNotesContent.append("→ \(followUp)")
            }
        }
        
        // Add general notes if available
        if !card.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            newNotesContent.append(card.notes)
        }
        
        let formattedNewNotes = newNotesContent.joined(separator: "\n")
        
        // Combine with existing notes
        var combinedNotes = person.notes
        if !combinedNotes.isEmpty && !formattedNewNotes.isEmpty {
            combinedNotes += "\n\n"
        }
        combinedNotes += formattedNewNotes
        
        // Update whereMet if provided and not already set
        var updatedWhereMet = person.whereMet
        if updatedWhereMet.isEmpty, let whereMet = card.whereMet, !whereMet.isEmpty {
            updatedWhereMet = whereMet
        }
        
        // Update group - use provided groupId, otherwise keep current
        var updatedGroupId = person.groupId
        if let groupId = groupId {
            updatedGroupId = groupId
        }
        
        // Update the person
        guard let index = viewModel.people.firstIndex(where: { $0.id == person.id }) else { return }
        var updatedPerson = person
        updatedPerson.notes = combinedNotes
        updatedPerson.whereMet = updatedWhereMet
        updatedPerson.groupId = updatedGroupId
        updatedPerson.lastContacted = Date()
        
        viewModel.people[index] = updatedPerson
        viewModel.savePeople()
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
    
    private func createNewPerson(from card: PersonCard, groupId: UUID? = nil) {
        // Format notes with bullet points
        var notesContent: [String] = []
        
        // Add key facts as bullets
        for fact in card.keyFacts {
            if !fact.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                notesContent.append("• \(fact)")
            }
        }
        
        // Add follow-ups with arrow prefix
        for followUp in card.followUps {
            if !followUp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                notesContent.append("→ \(followUp)")
            }
        }
        
        // Add general notes
        if !card.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            notesContent.append(card.notes)
        }
        
        let formattedNotes = notesContent.isEmpty ? "" : notesContent.joined(separator: "\n")
        let whereMet = card.whereMet ?? ""
        
        // Use provided groupId, otherwise use context group
        let finalGroupId = groupId ?? group?.id
        
        // Create new person
        let person = Person(
            name: card.name.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: formattedNotes,
            groupId: finalGroupId,
            whereMet: whereMet,
            lastContacted: Date()
        )
        
        viewModel.people.append(person)
        viewModel.savePeople()
    }
}

// MARK: - Audio Recorder

class AudioRecorder: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published var isRecording = false
    @Published var recordingTime: TimeInterval = 0
    @Published var recordingURL: URL?
    
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    
    var formattedTime: String {
        let minutes = Int(recordingTime) / 60
        let seconds = Int(recordingTime) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    func startRecording() {
        // Request permission if needed
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            guard granted else { return }
            
            DispatchQueue.main.async {
                self?.startRecordingInternal()
            }
        }
    }
    
    private func startRecordingInternal() {
        let audioSession = AVAudioSession.sharedInstance()
        
        do {
            try audioSession.setCategory(.record, mode: .default)
            try audioSession.setActive(true)
        } catch {
            print("Failed to set up audio session: \(error)")
            return
        }
        
        // Create recording URL in documents directory
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("voice_note_\(UUID().uuidString).m4a")
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.record()
            
            isRecording = true
            recordingTime = 0
            recordingURL = nil
            
            // Start timer
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                DispatchQueue.main.async {
                    self.recordingTime += 0.1
                }
            }
        } catch {
            print("Failed to start recording: \(error)")
        }
    }
    
    func stopRecording() {
        audioRecorder?.stop()
        timer?.invalidate()
        timer = nil
        
        isRecording = false
        
        if let url = audioRecorder?.url {
            recordingURL = url
        }
        
        // Deactivate audio session
        try? AVAudioSession.sharedInstance().setActive(false)
    }
    
    // MARK: - AVAudioRecorderDelegate
    
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if flag {
            recordingURL = recorder.url
        }
    }
}

#Preview {
    VoiceCaptureSheet(
        viewModel: NamesViewModel(),
        groupsViewModel: GroupsViewModel(),
        group: nil
    )
}

