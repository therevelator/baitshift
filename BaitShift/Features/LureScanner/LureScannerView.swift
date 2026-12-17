import SwiftUI
import Vision
import AVFoundation

struct LureScannerView: View {
    @EnvironmentObject private var sessionService: SessionService
    @EnvironmentObject private var pressureMonitor: PressureMonitor
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings
    @EnvironmentObject private var aiAssistant: AIAssistant

    @State private var capturedImage: UIImage?
    @State private var analysisResult: LureAnalysisResult?
    @State private var recommendations: [LocalizedRecommendation] = []
    @State private var isAnalyzing: Bool = false
    @State private var showImagePicker: Bool = false
    @State private var showCamera: Bool = false
    @State private var error: String?
    @State private var aiAssessment: String?
    @State private var isAssessing: Bool = false
    @State private var showAI: Bool = false

    private let analyzer = LureVisionAnalyzer()
    private let engine = RecommendationEngine()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    imageCaptureSection
                    if isAnalyzing {
                        analyzingIndicator
                    } else if let result = analysisResult {
                        analysisResultSection(result)
                        aiVerdictSection
                        if !recommendations.isEmpty {
                            recommendationsSection
                        }
                    } else {
                        instructionsSection
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.bottom, 80)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.scanner")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
            .sheet(isPresented: $showImagePicker) {
                ImagePickerView(image: $capturedImage, sourceType: .photoLibrary)
                    .ignoresSafeArea()
                    .onChange(of: capturedImage) { img in
                        if img != nil { analyzeImage() }
                    }
            }
            .sheet(isPresented: $showCamera) {
                ImagePickerView(image: $capturedImage, sourceType: .camera)
                    .ignoresSafeArea()
                    .onChange(of: capturedImage) { img in
                        if img != nil { analyzeImage() }
                    }
            }
            .sheet(isPresented: $showAI) {
                AIAssistantView(grounding: AIGroundingBuilder.build(
                    session: sessionService.activeSession,
                    pressureMonitor: pressureMonitor,
                    locationManager: locationManager,
                    language: appSettings.language,
                    lure: analysisResult
                ))
            }
        }
    }

    // MARK: - Image Capture

    private var imageCaptureSection: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg)
                    .fill(AppTheme.Colors.surface)
                    .frame(height: 220)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.CornerRadius.lg)
                            .stroke(AppTheme.Colors.border, style: StrokeStyle(lineWidth: 1, dash: [6]))
                    )

                if let img = capturedImage {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .clipped()
                        .cornerRadius(AppTheme.CornerRadius.lg)
                } else {
                    VStack(spacing: AppTheme.Spacing.sm) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 48))
                            .foregroundColor(AppTheme.Colors.textDisabled)
                        Text(LocalizedStringKey("scanner.placeholder"))
                            .font(AppTheme.Typography.body)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                }
            }

            HStack(spacing: AppTheme.Spacing.md) {
                Button {
                    showCamera = true
                } label: {
                    Label(LocalizedStringKey("scanner.camera"), systemImage: "camera.fill")
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(AppTheme.Spacing.md)
                        .background(AppTheme.Colors.accent)
                        .cornerRadius(AppTheme.CornerRadius.md)
                }

                Button {
                    showImagePicker = true
                } label: {
                    Label(LocalizedStringKey("scanner.gallery"), systemImage: "photo.fill")
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(AppTheme.Spacing.md)
                        .background(AppTheme.Colors.surface)
                        .cornerRadius(AppTheme.CornerRadius.md)
                }
            }
        }
    }

    // MARK: - Analyzing Indicator

    private var analyzingIndicator: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(AppTheme.Colors.accent)
            Text(LocalizedStringKey("scanner.analyzing"))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding(AppTheme.Spacing.xl)
    }

    // MARK: - Analysis Result

    private func analysisResultSection(_ result: LureAnalysisResult) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("scanner.result.title"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            VStack(spacing: AppTheme.Spacing.sm) {
                if let lureType = result.detectedLureType {
                    resultRow(icon: "target", label: "scanner.lure_type",
                              value: lureType.localizedKey.localized(language: appSettings.language))
                }
                resultRow(icon: "ruler.fill", label: "scanner.size",
                          value: result.estimatedSize.rawValue.capitalized)
                resultRow(icon: "sparkles", label: "scanner.flashiness",
                          value: result.flashiness.rawValue.capitalized)
                resultRow(icon: "paintbrush.pointed.fill", label: "scanner.presentation",
                          value: result.presentation.rawValue.capitalized)

                if !result.estimatedColors.isEmpty {
                    resultRow(icon: "paintpalette.fill", label: "scanner.colors",
                              value: result.estimatedColors.joined(separator: ", "))
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private func resultRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: icon)
                .foregroundColor(AppTheme.Colors.accent)
                .font(.system(size: 14))
                .frame(width: 20)
            Text(LocalizedStringKey(label))
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
            Text(value)
                .font(AppTheme.Typography.callout)
                .foregroundColor(AppTheme.Colors.textPrimary)
        }
    }

    // MARK: - AI Verdict Section

    @ViewBuilder
    private var aiVerdictSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: "sparkles")
                    .foregroundColor(AppTheme.Colors.accent)
                Text(LocalizedStringKey("scanner.ai.title"))
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
            }

            if isAssessing {
                HStack(spacing: AppTheme.Spacing.sm) {
                    ProgressView().tint(AppTheme.Colors.accent)
                    Text(LocalizedStringKey("scanner.ai.thinking"))
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            } else if let verdict = aiAssessment {
                Text(verdict)
                    .font(AppTheme.Typography.body)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    showAI = true
                } label: {
                    HStack(spacing: AppTheme.Spacing.xs) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                        Text(LocalizedStringKey("scanner.ai.ask_more"))
                    }
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.accent)
                }
                .padding(.top, AppTheme.Spacing.xs)
            } else if case .unavailable = aiAssistant.availability {
                Text(LocalizedStringKey("scanner.ai.unavailable"))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Recommendations Section

    private var recommendationsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("scanner.recommendations"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            ForEach(recommendations) { rec in
                RecommendationCardView(recommendation: rec, isExpanded: false)
            }
        }
    }

    // MARK: - Instructions

    private var instructionsSection: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            VStack(spacing: AppTheme.Spacing.sm) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 48))
                    .foregroundColor(AppTheme.Colors.accent)
                Text(LocalizedStringKey("scanner.instructions.title"))
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                Text(LocalizedStringKey("scanner.instructions.subtitle"))
                    .font(AppTheme.Typography.body)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                instructionStep(number: "1", key: "scanner.step1")
                instructionStep(number: "2", key: "scanner.step2")
                instructionStep(number: "3", key: "scanner.step3")
            }
            .padding(AppTheme.Spacing.md)
            .cardStyle()
        }
        .padding(.top, AppTheme.Spacing.md)
    }

    private func instructionStep(number: String, key: String) -> some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.sm) {
            Text(number)
                .font(AppTheme.Typography.caption2)
                .foregroundColor(.white)
                .frame(width: 20, height: 20)
                .background(AppTheme.Colors.accent)
                .clipShape(Circle())
            Text(LocalizedStringKey(key))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Analysis

    private func analyzeImage() {
        guard let image = capturedImage else { return }
        isAnalyzing = true
        analysisResult = nil
        recommendations = []
        aiAssessment = nil
        isAssessing = false

        Task {
            let result = await analyzer.analyze(image: image)
            await MainActor.run {
                analysisResult = result
                isAnalyzing = false
                if let result, let session = sessionService.activeSession {
                    let context = ContextBuilder.build(
                        from: session,
                        pressureMonitor: pressureMonitor,
                        lastActivityDate: nil
                    )
                    if let lureType = result.detectedLureType {
                        recommendations = engine.analyzeLure(type: lureType, context: context, language: appSettings.language)
                    }
                }
                if let result { runAIAssessment(for: result) }
            }
        }
    }

    /// Vision perceives the lure from the photo; the on-device model then reasons
    /// over those facts + current conditions to produce a practical verdict.
    private func runAIAssessment(for result: LureAnalysisResult) {
        aiAssistant.refreshAvailability()
        guard aiAssistant.isAvailable else { return }
        isAssessing = true
        aiAssessment = nil
        aiAssistant.resetConversation()

        let grounding = AIGroundingBuilder.build(
            session: sessionService.activeSession,
            pressureMonitor: pressureMonitor,
            locationManager: locationManager,
            language: appSettings.language,
            lure: result
        )
        let question = AIGroundingBuilder.lureAssessmentQuestion(language: appSettings.language)

        Task {
            let verdict = await aiAssistant.answer(question: question, grounding: grounding)
            await MainActor.run {
                aiAssessment = verdict
                isAssessing = false
            }
        }
    }
}

// MARK: - Lure Vision Analyzer

actor LureVisionAnalyzer {

    func analyze(image: UIImage) async -> LureAnalysisResult? {
        guard let cgImage = image.cgImage else { return nil }

        var detectedType: LureType? = nil
        var colors: [String] = []
        var size: LureAnalysisResult.LureSize = .medium
        var flashiness: LureAnalysisResult.Flashiness = .moderate
        var presentation: LureAnalysisResult.LurePresentation = .natural

        // Vision: classify image
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])

        if let observations = request.results {
            let labels = observations
                .filter { $0.confidence > 0.1 }
                .map { $0.identifier.lowercased() }

            // Detect lure type from Vision labels
            if labels.contains(where: { $0.contains("spoon") || $0.contains("metal") }) {
                detectedType = .spoon
                flashiness = .flashy
            } else if labels.contains(where: { $0.contains("rubber") || $0.contains("plastic") || $0.contains("worm") }) {
                detectedType = .softPlastic
                flashiness = .matte
            } else if labels.contains(where: { $0.contains("lure") || $0.contains("crankbait") || $0.contains("plug") }) {
                detectedType = .crankbait
                flashiness = .moderate
            } else if labels.contains(where: { $0.contains("spinner") || $0.contains("blade") }) {
                detectedType = .spinner
                flashiness = .flashy
            } else if labels.contains(where: { $0.contains("jig") }) {
                detectedType = .jig
                flashiness = .matte
            }
        }

        // Dominant color analysis
        colors = estimateDominantColors(from: cgImage)

        // Estimate size from image dimensions
        let aspectRatio = Double(cgImage.width) / Double(cgImage.height)
        if aspectRatio > 3.0 { size = .large }
        else if aspectRatio > 2.0 { size = .medium }
        else { size = .small }

        // Estimate presentation from color brightness
        let avgBrightness = estimateBrightness(from: cgImage)
        if avgBrightness > 0.6 {
            flashiness = .flashy
            presentation = .aggressive
        } else {
            presentation = .natural
        }

        return LureAnalysisResult(
            detectedLureType: detectedType,
            estimatedColors: colors,
            estimatedSize: size,
            flashiness: flashiness,
            presentation: presentation,
            recommendations: []
        )
    }

    private func estimateDominantColors(from image: CGImage) -> [String] {
        guard let data = image.dataProvider?.data,
              let bytes = CFDataGetBytePtr(data) else { return [] }

        let width = image.width
        let height = image.height
        let bytesPerPixel = image.bitsPerPixel / 8
        let step = max(1, (width * height) / 100)

        var r: Double = 0, g: Double = 0, b: Double = 0
        var count = 0

        for i in stride(from: 0, to: width * height, by: step) {
            let offset = i * bytesPerPixel
            r += Double(bytes[offset])
            g += Double(bytes[offset + 1])
            b += Double(bytes[offset + 2])
            count += 1
        }

        guard count > 0 else { return ["unknown"] }
        r /= Double(count) * 255
        g /= Double(count) * 255
        b /= Double(count) * 255

        var dominantColors: [String] = []
        if r > 0.6 && g < 0.4 && b < 0.4 { dominantColors.append("roșu") }
        if g > 0.6 && r < 0.4 && b < 0.4 { dominantColors.append("verde") }
        if b > 0.6 && r < 0.4 && g < 0.4 { dominantColors.append("albastru") }
        if r > 0.6 && g > 0.6 { dominantColors.append("galben") }
        if r > 0.7 && g > 0.7 && b > 0.7 { dominantColors.append("alb") }
        if r < 0.2 && g < 0.2 && b < 0.2 { dominantColors.append("negru") }
        if r > 0.5 && g > 0.4 && b < 0.3 { dominantColors.append("portocaliu") }
        if dominantColors.isEmpty { dominantColors.append("natural") }

        return dominantColors
    }

    private func estimateBrightness(from image: CGImage) -> Double {
        guard let data = image.dataProvider?.data,
              let bytes = CFDataGetBytePtr(data) else { return 0.5 }
        let total = image.width * image.height
        let step = max(1, total / 200)
        let bpp = image.bitsPerPixel / 8
        var brightness: Double = 0
        var count = 0
        for i in stride(from: 0, to: total, by: step) {
            let o = i * bpp
            let r = Double(bytes[o]) / 255
            let g = Double(bytes[o + 1]) / 255
            let bv = Double(bytes[o + 2]) / 255
            brightness += 0.299 * r + 0.587 * g + 0.114 * bv
            count += 1
        }
        return count > 0 ? brightness / Double(count) : 0.5
    }
}

// MARK: - Image Picker

struct ImagePickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    var sourceType: UIImagePickerController.SourceType

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = sourceType
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView
        init(_ parent: ImagePickerView) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
                parent.image = img
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
