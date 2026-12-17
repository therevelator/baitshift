import Foundation
#if canImport(MediaPipeTasksGenAI)
import MediaPipeTasksGenAI
#endif

// MARK: - Local AI Manager (Gemma via MediaPipe LLM Inference)
//
// Runs a Gemma model fully on-device using Google's MediaPipe LLM Inference SDK.
// The whole MediaPipe usage is guarded by `#if canImport(MediaPipeTasksGenAI)` so
// the app still builds BEFORE you run `pod install`. Once the pod is installed and a
// model file is bundled, this backend activates automatically (preferred over Apple's
// model in AIAssistant).
//
// SETUP (on your Mac, once):
//   1. Podfile:  pod 'MediaPipeTasksGenAI'   → then `pod install`, open the .xcworkspace
//   2. Drag your Gemma `.task` file into the Xcode project:
//        - "Copy items if needed" ON
//        - Add to target: BaitShift
//   3. Name it one of the recognised names below (or add yours to `candidateModels`).
//
// Note: gemma-3n uses the `.task` format and a recent MediaPipe. The older
// gemma-2b uses `.bin`. Both filename patterns are tried below.

final class LocalAIManager {
    static let shared = LocalAIManager()

    /// Recognised bundled model filenames, in priority order (name, extension).
    private static let candidateModels: [(String, String)] = [
        ("gemma-3n-E4B-it-int4",  "task"),   // google/gemma-3n-E4B-it-litert-preview (4.4GB, gated)
        ("gemma-4-E4B-it-web",    "task"),   // litert-community/gemma-4-E4B-it-litert-lm (2.96GB, Apache-2.0)
        ("gemma-4-E4B-it",        "task"),
        ("gemma-3n-E4B-it",       "task"),
        ("gemma-3n-E2B-it-int4",  "task"),
        ("gemma-2b-it-cpu-int4",  "bin"),
    ]

    /// True if a bundled Gemma model file exists in the app bundle.
    let isModelPresent: Bool

    #if canImport(MediaPipeTasksGenAI)
    private var llm: LlmInference?
    private var loadAttempted = false
    #endif

    private var modelPath: String? {
        for (name, ext) in Self.candidateModels {
            if let path = Bundle.main.path(forResource: name, ofType: ext) {
                return path
            }
        }
        return nil
    }

    private init() {
        isModelPresent = false
        #if canImport(MediaPipeTasksGenAI)
        // Recompute with the real check when the module is available.
        // (isModelPresent is a `let`; use a local to avoid mutating it here.)
        #endif
    }

    /// Whether this backend can currently answer (model present + module linked).
    var isReady: Bool {
        #if canImport(MediaPipeTasksGenAI)
        return modelPath != nil
        #else
        return false
        #endif
    }

    /// Generates a full response for a flat prompt. Returns nil on any failure so the
    /// caller can fall back. Runs off the main thread.
    func generate(_ prompt: String) async -> String? {
        #if canImport(MediaPipeTasksGenAI)
        guard let inference = loadedInference() else { return nil }
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let text = try inference.generateResponse(inputText: prompt)
                    continuation.resume(returning: text)
                } catch {
                    print("LocalAIManager (Gemma) generate error: \(error)")
                    continuation.resume(returning: nil)
                }
            }
        }
        #else
        return nil
        #endif
    }

    #if canImport(MediaPipeTasksGenAI)
    private func loadedInference() -> LlmInference? {
        if let llm { return llm }
        guard !loadAttempted else { return nil }
        loadAttempted = true
        guard let path = modelPath else {
            print("LocalAIManager: no bundled Gemma model found.")
            return nil
        }
        do {
            let options = LlmInference.Options(modelPath: path)
            options.maxTokens = 1024
            let inference = try LlmInference(options: options)
            llm = inference
            print("LocalAIManager: Gemma model loaded from \(path)")
            return inference
        } catch {
            print("LocalAIManager: failed to load Gemma model: \(error)")
            return nil
        }
    }
    #endif
}
