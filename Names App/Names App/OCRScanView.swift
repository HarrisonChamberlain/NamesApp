//
//  OCRScanView.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI
import UIKit
import Vision
import AVFoundation
import CoreImage

struct OCRScanView: View {
    @ObservedObject var viewModel: NamesViewModel
    @ObservedObject var groupsViewModel: GroupsViewModel
    let group: Group
    @Environment(\.dismiss) var dismiss
    
    // MARK: - State
    @State private var showReview = false
    @State private var scannedImage: UIImage?
    @State private var extractedProfilePicture: UIImage?
    @State private var isProcessing = false
    @State private var recognizedText = ""
    @State private var detectedName = ""
    @State private var editedName = ""
    @State private var lastCreatedName = ""
    @State private var showStatusMessage = false
    @State private var autoDetectEnabled = true  // Auto-enabled by default
    @State private var lastDetectedName = ""
    
    // OpenAI client for vision API
    private let openAIClient = OpenAIClient(apiKey: OpenAIConfig.getAPIKey())
    
    // Region selection state
    @State private var selectionStart: CGPoint?
    @State private var selectionEnd: CGPoint?
    @State private var isSelecting = false
    @State private var selectedRegion: CGRect?
    
    // MARK: - Body
    var body: some View {
        ZStack {
            if showReview {
                reviewScreen
            } else {
                cameraScreen
            }
        }
        .navigationTitle("Continuous Scan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Done") {
                    dismiss()
                }
            }
        }
    }
    
    // MARK: - Camera Screen
    private var cameraScreen: some View {
        let autoDetectHandler: ((UIImage) -> Void)? = autoDetectEnabled ? { image in
            handleAutoDetect(image)
        } : nil
        
        return ZStack {
            CameraPreviewView(
                onCapture: handleCapture,
                onAutoDetect: autoDetectHandler,
                selectedRegion: selectedRegion
            )
            .ignoresSafeArea()
            
            // Region selection overlay
            regionSelectionOverlay
            
            VStack {
                // Top status messages
            VStack(spacing: 12) {
                    if autoDetectEnabled {
                        autoDetectStatus
                    }
                    
                    if showStatusMessage {
                        successStatus
                    }
                }
                .padding(.top, 60)
                
                Spacer()
                
                // Bottom controls
                bottomControls
            }
        }
    }
    
    private var regionSelectionOverlay: some View {
        GeometryReader { geometry in
            ZStack {
                // Selection rectangle (while dragging)
                if let start = selectionStart, let end = selectionEnd {
                    let rect = CGRect(
                        x: min(start.x, end.x),
                        y: min(start.y, end.y),
                        width: abs(end.x - start.x),
                        height: abs(end.y - start.y)
                    )
                    
                    // Selection border
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.yellow, lineWidth: 3)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                    
                    // Corner handles
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: 20, height: 20)
                        .position(x: rect.minX, y: rect.minY)
                    
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: 20, height: 20)
                        .position(x: rect.maxX, y: rect.minY)
                    
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: 20, height: 20)
                        .position(x: rect.minX, y: rect.maxY)
                    
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: 20, height: 20)
                        .position(x: rect.maxX, y: rect.maxY)
                }
                
                // Confirmed selection (after drag ends)
                if let region = selectedRegion, selectionStart == nil {
                    let rect = CGRect(
                        x: region.origin.x * geometry.size.width,
                        y: region.origin.y * geometry.size.height,
                        width: region.width * geometry.size.width,
                        height: region.height * geometry.size.height
                    )
                    
                    // Selection border
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.green, lineWidth: 3)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 20)
                    .onChanged { value in
                        if !isSelecting {
                            isSelecting = true
                            selectionStart = value.startLocation
                        }
                        selectionEnd = value.location
                    }
                    .onEnded { value in
                        isSelecting = false
                        if let start = selectionStart, let end = selectionEnd {
                            let rect = CGRect(
                                x: min(start.x, end.x),
                                y: min(start.y, end.y),
                                width: abs(end.x - start.x),
                                height: abs(end.y - start.y)
                            )
                            
                            // Only save if the selection is large enough
                            if rect.width > 50 && rect.height > 50 {
                                // Convert screen coordinates to normalized coordinates (0-1)
                                let normalizedRect = CGRect(
                                    x: rect.minX / geometry.size.width,
                                    y: rect.minY / geometry.size.height,
                                    width: rect.width / geometry.size.width,
                                    height: rect.height / geometry.size.height
                                )
                                selectedRegion = normalizedRect
                                // Clear drag points to show confirmed selection
                                selectionStart = nil
                                selectionEnd = nil
                            } else {
                                // Clear selection if too small
                                selectionStart = nil
                                selectionEnd = nil
                                selectedRegion = nil
                            }
                        }
                    }
            )
        }
    }
    
    private var autoDetectStatus: some View {
        HStack {
            Image(systemName: "eye.fill")
                .foregroundColor(.blue)
            Text("Auto-detecting names...")
                .font(.caption)
                .foregroundColor(.white)
            if !lastDetectedName.isEmpty {
                Text("Found: \(lastDetectedName)")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(Color.black.opacity(0.7))
        .cornerRadius(10)
    }
    
    private var successStatus: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text("✓ \(lastCreatedName) created")
                .font(.headline)
                .foregroundColor(.white)
        }
        .padding()
        .background(Color.black.opacity(0.7))
        .cornerRadius(10)
        .transition(.opacity.combined(with: .move(edge: .top)))
        .animation(.easeInOut(duration: 0.3), value: showStatusMessage)
    }
    
    private var bottomControls: some View {
        HStack {
            // Clear selection button
            if selectedRegion != nil {
                Button(action: {
                    selectionStart = nil
                    selectionEnd = nil
                    selectedRegion = nil
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.red.opacity(0.7))
                        .clipShape(Circle())
                }
            }
            
            Spacer()
            
            // Status indicator
            if isProcessing {
                HStack {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Processing...")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.leading, 8)
                }
                .padding()
                .background(Color.black.opacity(0.6))
                .cornerRadius(20)
            } else {
                VStack(spacing: 4) {
                    Text("Ready to capture")
                        .font(.caption)
                        .foregroundColor(.white)
                    if selectedRegion != nil {
                        Text("Region selected")
                            .font(.caption2)
                            .foregroundColor(.yellow)
                    } else {
                        Text("Tap to focus • Drag to select")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.6))
                .cornerRadius(20)
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.bottom, 100)
    }
    
    // MARK: - Review Screen
    private var reviewScreen: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Photo preview
                photoPreview
                
                // Name field
                nameField
                
                // Detected text
                if !recognizedText.isEmpty {
                    detectedTextPreview
                }
                
                // Action buttons
                actionButtons
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }
    
    @ViewBuilder
    private var photoPreview: some View {
                if let profilePic = extractedProfilePicture {
                    VStack(spacing: 12) {
                Text("Extracted Photo")
                            .font(.caption)
                            .foregroundColor(.secondary)
                SwiftUI.Image(uiImage: profilePic)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 200, height: 200)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.blue, lineWidth: 3))
                            .shadow(radius: 5)
                    }
            .padding(.top, 20)
                } else if let image = scannedImage {
                    VStack(spacing: 12) {
                        Text("Full Image")
                            .font(.caption)
                            .foregroundColor(.secondary)
                SwiftUI.Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 300)
                            .cornerRadius(10)
                            .shadow(radius: 5)
            }
            .padding(.top, 20)
        } else {
            EmptyView()
        }
    }
    
    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Name")
                .font(.headline)
                    .foregroundColor(.secondary)
            TextField("Enter name", text: $editedName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                .font(.title2)
        }
                    .padding(.horizontal)
    }
                
    private var detectedTextPreview: some View {
                    VStack(alignment: .leading, spacing: 8) {
            Text("Detected Text")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        ScrollView {
                            Text(recognizedText)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                        }
                        .frame(maxHeight: 100)
                    }
                    .padding(.horizontal)
                }
                
    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Looks Good button
            Button(action: confirmAndCreate) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                    Text("Looks Good")
                        .font(.headline)
                }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(editedName.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.green)
                .cornerRadius(12)
            }
            .disabled(editedName.trimmingCharacters(in: .whitespaces).isEmpty)
            
            // Try Again button
            Button(action: tryAgain) {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Try Again")
                .font(.headline)
                }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                .background(Color.orange)
                .cornerRadius(12)
            }
            
            // Skip button
            Button(action: skip) {
                HStack {
                    Image(systemName: "xmark")
                    Text("Skip")
                    .font(.headline)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .cornerRadius(12)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 40)
    }
    
    // MARK: - Actions
    private func handleCapture(_ image: UIImage) {
        print("📸 Photo captured, size: \(image.size)")
        scannedImage = image
        isProcessing = true
        showStatusMessage = false
        Task {
            await processImage(image)
        }
    }
    
    private func handleAutoDetect(_ image: UIImage) {
        Task {
            // Crop to selected region if available
            let imageToProcess: UIImage
            if let region = selectedRegion {
                let imageSize = image.size
                let cropRect = CGRect(
                    x: region.origin.x * imageSize.width,
                    y: region.origin.y * imageSize.height,
                    width: region.width * imageSize.width,
                    height: region.height * imageSize.height
                )
                let clampedRect = CGRect(
                    x: max(0, min(cropRect.origin.x, imageSize.width - cropRect.width)),
                    y: max(0, min(cropRect.origin.y, imageSize.height - cropRect.height)),
                    width: min(cropRect.width, imageSize.width - max(0, cropRect.origin.x)),
                    height: min(cropRect.height, imageSize.height - max(0, cropRect.origin.y))
                )
                if let cgImage = image.cgImage?.cropping(to: clampedRect) {
                    imageToProcess = UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
                } else {
                    imageToProcess = image
                }
            } else {
                imageToProcess = image
            }
            
            // Use ChatGPT Vision API for name detection
            do {
                if let detectedName = try await openAIClient.extractNameFromImage(imageToProcess) {
                    await MainActor.run {
                        if detectedName != lastDetectedName {
                            lastDetectedName = detectedName
                            let generator = UINotificationFeedbackGenerator()
                            generator.notificationOccurred(.success)
                        }
                    }
                }
            } catch {
                print("⚠️ Error detecting name with ChatGPT: \(error.localizedDescription)")
                // Silently fail for auto-detection - don't show errors to user
            }
        }
    }
    
    private func processImage(_ image: UIImage) async {
        // Crop image to selected region if one is set
        let imageToProcess: UIImage
        if let region = selectedRegion {
            // Convert normalized coordinates to image coordinates
            let imageSize = image.size
            let cropRect = CGRect(
                x: region.origin.x * imageSize.width,
                y: region.origin.y * imageSize.height,
                width: region.width * imageSize.width,
                height: region.height * imageSize.height
            )
            
            // Ensure crop rect is within image bounds
            let clampedRect = CGRect(
                x: max(0, min(cropRect.origin.x, imageSize.width - cropRect.width)),
                y: max(0, min(cropRect.origin.y, imageSize.height - cropRect.height)),
                width: min(cropRect.width, imageSize.width - max(0, cropRect.origin.x)),
                height: min(cropRect.height, imageSize.height - max(0, cropRect.origin.y))
            )
            
            if let cgImage = image.cgImage?.cropping(to: clampedRect) {
                imageToProcess = UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
            } else {
                imageToProcess = image
            }
        } else {
            imageToProcess = image
        }
        
        // Use ChatGPT Vision API to extract person information
        var personCard: PersonCard?
        var profilePic: UIImage?
        
        // Run both operations concurrently
        async let personCardTask = try? openAIClient.extractPersonFromImage(imageToProcess)
        async let profilePicTask = extractProfilePictureAsync(from: image)
        
        // Wait for both to complete
        personCard = await personCardTask
        profilePic = await profilePicTask
        
        await MainActor.run {
            if let card = personCard {
                // Extract information from PersonCard
                detectedName = card.name
                editedName = card.name
                recognizedText = card.notes
                
                // If there are additional details, append them to notes
                var fullNotes = card.notes
                if !card.keyFacts.isEmpty {
                    fullNotes += "\n\nKey Facts:\n" + card.keyFacts.joined(separator: "\n")
                }
                if !card.followUps.isEmpty {
                    fullNotes += "\n\nFollow-ups:\n" + card.followUps.joined(separator: "\n")
                }
                if let whereMet = card.whereMet, !whereMet.isEmpty {
                    fullNotes += "\n\nWhere met: \(whereMet)"
                }
                recognizedText = fullNotes
            } else {
                // Fallback if ChatGPT fails
                recognizedText = ""
                detectedName = ""
                editedName = ""
            }
            
            extractedProfilePicture = profilePic
            isProcessing = false
            showReview = true
        }
    }
    
    // Helper function to extract profile picture asynchronously
    private func extractProfilePictureAsync(from image: UIImage) async -> UIImage? {
        return await withCheckedContinuation { continuation in
            OCRService.shared.extractProfilePicture(from: image) { result in
                switch result {
                case .success(let pic):
                    continuation.resume(returning: pic)
                case .failure:
                    continuation.resume(returning: nil)
                }
            }
        }
    }
    
    private func getProfilePictureLocation(from image: UIImage, completion: @escaping (CGRect?) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(nil)
            return
        }
        
        let request = VNDetectFaceRectanglesRequest { request, error in
            if let error = error {
                completion(nil)
                return
            }
            
            guard let observations = request.results as? [VNFaceObservation],
                  let largestFace = observations.max(by: { face1, face2 in
                      let area1 = face1.boundingBox.width * face1.boundingBox.height
                      let area2 = face2.boundingBox.width * face2.boundingBox.height
                      return area1 < area2
                  }) else {
                completion(nil)
                return
            }
            
            var boundingBox = largestFace.boundingBox
            let expansion: CGFloat = 0.5
            boundingBox.origin.x = max(0, boundingBox.origin.x - boundingBox.width * expansion)
            boundingBox.origin.y = max(0, boundingBox.origin.y - boundingBox.height * expansion)
            boundingBox.size.width = min(1 - boundingBox.origin.x, boundingBox.size.width * (1 + 2 * expansion))
            boundingBox.size.height = min(1 - boundingBox.origin.y, boundingBox.size.height * (1 + 2 * expansion))
            
            completion(boundingBox)
        }
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            completion(nil)
        }
    }
    
    private func confirmAndCreate() {
        let trimmedName = editedName.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }
        
        // Try to extract additional info from recognizedText if it contains PersonCard-like data
        var whereMet = ""
        var notes = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Simple parsing: look for "Where met:" pattern
        if let whereMetRange = notes.range(of: "Where met:") {
            let afterWhereMet = String(notes[whereMetRange.upperBound...])
            whereMet = afterWhereMet.components(separatedBy: "\n").first?.trimmingCharacters(in: .whitespaces) ?? ""
            // Remove the "Where met:" line from notes
            notes = notes.replacingOccurrences(of: "Where met: \(whereMet)", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        var person = Person(
            name: trimmedName,
            notes: notes,
            groupId: group.id,
            whereMet: whereMet
        )
        
        if let profilePic = extractedProfilePicture,
           let photoFileName = ImageManager.shared.saveImage(profilePic, for: person.id) {
            person.photoFileName = photoFileName
        }
        
        viewModel.people.append(person)
        viewModel.savePeople()
        
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        lastCreatedName = trimmedName
        showStatusMessage = true
        
        resetForNextScan()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation {
                showStatusMessage = false
            }
        }
    }
    
    private func tryAgain() {
        resetForNextScan()
    }
    
    private func skip() {
        resetForNextScan()
    }
    
    private func resetForNextScan() {
        scannedImage = nil
        extractedProfilePicture = nil
        recognizedText = ""
        detectedName = ""
        editedName = ""
        isProcessing = false
        showReview = false
        // Keep selection region - user might want to scan multiple items in same area
        // selectionStart = nil
        // selectionEnd = nil
        // selectedRegion = nil
    }
}

// MARK: - Camera Preview View

struct CameraPreviewView: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    let onAutoDetect: ((UIImage) -> Void)?
    let selectedRegion: CGRect?
    
    func makeUIViewController(context: Context) -> CameraViewController {
        let controller = CameraViewController()
        controller.onCapture = onCapture
        controller.onAutoDetect = onAutoDetect
        return controller
    }
    
    func updateUIViewController(_ uiViewController: CameraViewController, context: Context) {
        uiViewController.onAutoDetect = onAutoDetect
    }
}

// MARK: - Camera View Controller

class CameraViewController: UIViewController {
    var captureSession: AVCaptureSession?
    var photoOutput: AVCapturePhotoOutput?
    var videoOutput: AVCaptureVideoDataOutput?
    var previewLayer: AVCaptureVideoPreviewLayer?
    var onCapture: ((UIImage) -> Void)?
    var onAutoDetect: ((UIImage) -> Void)?
    
    private var currentZoomFactor: CGFloat = 1.0
    private var lastAutoDetectTime: Date = Date()
    private let autoDetectInterval: TimeInterval = 1.0
    private var captureButton: UIButton?
    private var zoomLabel: UILabel?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupCamera()
        setupGestures()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let session = captureSession, !session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if let session = captureSession, session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                session.stopRunning()
            }
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
        if let button = captureButton {
            button.center = CGPoint(x: view.bounds.midX, y: view.bounds.maxY - 100)
        }
    }
    
    // MARK: - Setup
    private var videoDevice: AVCaptureDevice?
    
    private func setupCamera() {
        let session = AVCaptureSession()
        session.sessionPreset = .photo
        
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice) else {
            return
        }
        
        self.videoDevice = videoDevice
        
        // Configure device for better focus and quality
        do {
            try videoDevice.lockForConfiguration()
            
            // For close-up shots, try to use the best available focus mode
            // Some devices support .locked focus mode which can be better for close-up
            if videoDevice.isFocusModeSupported(.continuousAutoFocus) {
                videoDevice.focusMode = .continuousAutoFocus
            }
            
            // Enable auto exposure
            if videoDevice.isExposureModeSupported(.continuousAutoExposure) {
                videoDevice.exposureMode = .continuousAutoExposure
            }
            
            // Enable subject area change monitoring for better autofocus
            videoDevice.isSubjectAreaChangeMonitoringEnabled = true
            
            // Set autofocus range restriction to near (helps with close-up focusing)
            if #available(iOS 13.0, *) {
                if videoDevice.isAutoFocusRangeRestrictionSupported {
                    videoDevice.autoFocusRangeRestriction = .near
                }
            }
            
            videoDevice.unlockForConfiguration()
        } catch {
            print("Error configuring camera: \(error)")
        }
        
        if session.canAddInput(videoInput) {
            session.addInput(videoInput)
        }
        
        // Photo output
        let output = AVCapturePhotoOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            photoOutput = output
        }
        
        // Video output for auto-detection
        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue.global(qos: .userInitiated))
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
            self.videoOutput = videoOutput
        }
        
        // Preview layer
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)
        self.previewLayer = previewLayer
        
        setupCaptureButton()
        
        captureSession = session
        
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
    }
    
    private func setupCaptureButton() {
        let button = UIButton(type: .custom)
        let config = UIImage.SymbolConfiguration(pointSize: 30, weight: .medium)
        button.setImage(UIImage(systemName: "camera.fill", withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.backgroundColor = UIColor.white.withAlphaComponent(0.3)
        button.layer.cornerRadius = 40
        button.frame = CGRect(x: 0, y: 0, width: 80, height: 80)
        button.center = CGPoint(x: view.bounds.midX, y: view.bounds.maxY - 100)
        button.addTarget(self, action: #selector(capturePhoto), for: .touchUpInside)
        button.layer.borderWidth = 4
        button.layer.borderColor = UIColor.white.cgColor
        button.autoresizingMask = [.flexibleTopMargin, .flexibleLeftMargin, .flexibleRightMargin]
        
        view.addSubview(button)
        captureButton = button
    }
    
    private func setupGestures() {
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        view.addGestureRecognizer(pinchGesture)
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        view.addGestureRecognizer(tapGesture)
    }
    
    // MARK: - Gesture Handlers
    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let device = videoDevice else { return }
        
        if gesture.state == .began {
            currentZoomFactor = device.videoZoomFactor
        }
        
        let minZoom: CGFloat = 1.0
        let maxZoom: CGFloat = min(device.activeFormat.videoMaxZoomFactor, 5.0)
        let zoom = currentZoomFactor * gesture.scale
        let clampedZoom = max(minZoom, min(zoom, maxZoom))
        
        do {
            try device.lockForConfiguration()
            
            // For close-up shots, avoid digital zoom if possible
            // Digital zoom reduces quality - better to move phone closer
            // But if user wants zoom, allow it
            device.videoZoomFactor = clampedZoom
            
            // Re-enable continuous autofocus after zoom
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            
            // Set autofocus range to near when zoomed in (likely close-up)
            if clampedZoom > 1.5 {
                if #available(iOS 13.0, *) {
                    if device.isAutoFocusRangeRestrictionSupported {
                        device.autoFocusRangeRestriction = .near
                    }
                }
            } else {
                if #available(iOS 13.0, *) {
                    if device.isAutoFocusRangeRestrictionSupported {
                        device.autoFocusRangeRestriction = .none
                    }
                }
            }
            
            device.unlockForConfiguration()
            
            // Update zoom indicator with warning if using digital zoom
            updateZoomIndicator(zoom: clampedZoom, maxZoom: maxZoom, isDigitalZoom: clampedZoom > 1.0)
        } catch {
            print("Error setting zoom: \(error)")
        }
    }
    
    private func updateZoomIndicator(zoom: CGFloat, maxZoom: CGFloat, isDigitalZoom: Bool = false) {
        DispatchQueue.main.async {
            if self.zoomLabel == nil {
                let label = UILabel()
                label.textColor = .white
                label.font = .systemFont(ofSize: 14, weight: .semibold)
                label.backgroundColor = UIColor.black.withAlphaComponent(0.7)
                label.textAlignment = .center
                label.layer.cornerRadius = 8
                label.clipsToBounds = true
                label.numberOfLines = 2
                label.frame = CGRect(x: 0, y: 0, width: 120, height: 50)
                label.center = CGPoint(x: self.view.bounds.midX, y: 100)
                self.view.addSubview(label)
                self.zoomLabel = label
            }
            
            if isDigitalZoom && zoom > 1.0 {
                // Warn about digital zoom quality loss
                self.zoomLabel?.text = String(format: "%.1fx (Digital)\nMove closer instead", zoom)
                self.zoomLabel?.textColor = .yellow
            } else {
                self.zoomLabel?.text = String(format: "%.1fx", zoom)
                self.zoomLabel?.textColor = .white
            }
            
            self.zoomLabel?.alpha = 1.0
            
            // Fade out after 3 seconds (longer if warning)
            let delay = isDigitalZoom ? 3.5 : 2.0
            UIView.animate(withDuration: 0.3, delay: delay, options: [], animations: {
                self.zoomLabel?.alpha = 0
            }, completion: nil)
        }
    }
    
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard let device = videoDevice,
              let previewLayer = previewLayer else { return }
        
        let location = gesture.location(in: view)
        let devicePoint = previewLayer.captureDevicePointConverted(fromLayerPoint: location)
        
        do {
            try device.lockForConfiguration()
            
            // For close-up focusing, use locked focus mode which can be more precise
            if device.isFocusPointOfInterestSupported {
                device.focusPointOfInterest = devicePoint
                
                // Try locked focus first for better close-up precision
                if device.isFocusModeSupported(.locked) {
                    device.focusMode = .locked
                } else {
                    device.focusMode = .autoFocus
                }
            }
            
            if device.isExposurePointOfInterestSupported {
                device.exposurePointOfInterest = devicePoint
                device.exposureMode = .autoExpose
            }
            
            // Set autofocus range restriction to near for close-up shots
            if #available(iOS 13.0, *) {
                if device.isAutoFocusRangeRestrictionSupported {
                    device.autoFocusRangeRestriction = .near
                }
            }
            
            device.unlockForConfiguration()
            
            showFocusIndicator(at: location)
            
            // Check if focus is likely to fail (too close) and show warning
            checkFocusDistance()
            
            // Switch back to continuous autofocus after focus completes
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                do {
                    try device.lockForConfiguration()
                    if device.isFocusModeSupported(.continuousAutoFocus) {
                        device.focusMode = .continuousAutoFocus
                    }
                    // Reset range restriction
                    if #available(iOS 13.0, *) {
                        if device.isAutoFocusRangeRestrictionSupported {
                            device.autoFocusRangeRestriction = .none
                        }
                    }
                    device.unlockForConfiguration()
                } catch {
                    print("Error resetting focus: \(error)")
                }
            }
        } catch {
            print("Error setting focus: \(error)")
        }
    }
    
    private func checkFocusDistance() {
        // Show a helpful message about minimum focus distance
        // Most phone cameras have ~10-20cm minimum focus distance
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if let label = self.zoomLabel {
                // Reuse zoom label to show focus tip
                label.text = "Keep 4-8 inches away\nfor best focus"
                label.textColor = .yellow
                label.alpha = 1.0
                
                UIView.animate(withDuration: 0.3, delay: 3.0, options: [], animations: {
                    label.alpha = 0
                }, completion: nil)
            }
        }
    }
    
    private func showFocusIndicator(at point: CGPoint) {
        let indicator = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 80))
        indicator.center = point
        indicator.layer.borderColor = UIColor.yellow.cgColor
        indicator.layer.borderWidth = 2
        indicator.layer.cornerRadius = 40
        indicator.alpha = 0.8
        view.addSubview(indicator)
        
        UIView.animate(withDuration: 0.3, animations: {
            indicator.transform = CGAffineTransform(scaleX: 1.5, y: 1.5)
            indicator.alpha = 0
        }) { _ in
            indicator.removeFromSuperview()
        }
    }
    
    @objc private func capturePhoto() {
        guard let output = photoOutput else {
            print("❌ Photo output not available")
            return
        }
        
        print("📸 Capture button tapped")
        
        // Use high quality photo settings
        var settings: AVCapturePhotoSettings
        if output.availablePhotoCodecTypes.contains(.hevc) {
            settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.hevc])
        } else {
            settings = AVCapturePhotoSettings()
        }
        
        // Enable high resolution if available
        if output.isHighResolutionCaptureEnabled {
            settings.isHighResolutionPhotoEnabled = true
        }
        
        // Enable depth data if available (for better quality)
        if output.isDepthDataDeliverySupported {
            settings.isDepthDataDeliveryEnabled = false // Not needed for our use case
        }
        
        print("📸 Starting photo capture with settings")
        output.capturePhoto(with: settings, delegate: self)
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraViewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            print("❌ Error capturing photo: \(error.localizedDescription)")
            return
        }
        
        print("✅ Photo processing finished")
        
        // Try to get high resolution CGImage first for better quality
        if let cgImage = photo.cgImageRepresentation() {
            print("📸 Using CGImage representation, size: \(cgImage.width)x\(cgImage.height)")
            // Get the correct orientation from the photo metadata
            let orientation = photo.metadata[String(kCGImagePropertyOrientation)] as? Int ?? 1
            let uiOrientation = UIImage.Orientation(rawValue: orientation) ?? .up
            let image = UIImage(cgImage: cgImage, scale: 1.0, orientation: uiOrientation)
            DispatchQueue.main.async {
                self.onCapture?(image)
            }
        } else if let imageData = photo.fileDataRepresentation(),
                  let image = UIImage(data: imageData) {
            print("📸 Using fileData representation, size: \(image.size), orientation: \(image.imageOrientation.rawValue)")
            // Use the image as-is to preserve orientation
            DispatchQueue.main.async {
                self.onCapture?(image)
            }
        } else {
            print("❌ Warning: Could not extract image from photo capture")
        }
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) {
        // Called when capture is complete
        if let error = error {
            print("❌ Error completing photo capture: \(error.localizedDescription)")
        } else {
            print("✅ Photo capture completed successfully")
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraViewController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard onAutoDetect != nil,
              Date().timeIntervalSince(lastAutoDetectTime) >= autoDetectInterval else {
            return
        }
        
        lastAutoDetectTime = Date()
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
        
        let image = UIImage(cgImage: cgImage)
        
        DispatchQueue.main.async {
            self.onAutoDetect?(image)
        }
    }
}
