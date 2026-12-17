import SwiftUI

// MARK: - Chat Message

struct AIChatMessage: Identifiable {
    let id = UUID()
    let role: Role
    var text: String
    var isPending: Bool = false

    enum Role { case user, assistant }
}

// MARK: - AI Assistant View

struct AIAssistantView: View {
    let grounding: AIGrounding

    @EnvironmentObject private var aiAssistant: AIAssistant
    @EnvironmentObject private var appSettings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var messages: [AIChatMessage] = []
    @State private var input: String = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if case .unavailable(let reason) = aiAssistant.availability {
                    unavailableBanner(reason)
                }
                chatArea
                inputBar
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("ai.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedStringKey("action.close")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        aiAssistant.resetConversation()
                        messages.removeAll()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .foregroundColor(AppTheme.Colors.accent)
                    }
                    .disabled(messages.isEmpty)
                }
            }
            .onAppear { aiAssistant.refreshAvailability() }
        }
    }

    // MARK: - Chat Area

    private var chatArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                    if messages.isEmpty {
                        emptyState
                    }
                    ForEach(messages) { message in
                        messageBubble(message)
                            .id(message.id)
                    }
                }
                .padding(AppTheme.Spacing.md)
            }
            .onChange(of: messages.count) { _ in
                if let last = messages.last {
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundColor(AppTheme.Colors.accent)
                Text(LocalizedStringKey("ai.empty.title"))
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(LocalizedStringKey("ai.empty.subtitle"))
                    .font(AppTheme.Typography.body)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            .padding(.top, AppTheme.Spacing.lg)

            if aiAssistant.isAvailable {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                    Text(LocalizedStringKey("ai.suggestions"))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .textCase(.uppercase)
                        .tracking(1.1)
                    ForEach(grounding.suggestedQuestions, id: \.self) { q in
                        Button { send(q) } label: {
                            HStack {
                                Text(q)
                                    .font(AppTheme.Typography.callout)
                                    .foregroundColor(AppTheme.Colors.textPrimary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.Colors.accent)
                            }
                            .padding(AppTheme.Spacing.md)
                            .cardStyle()
                        }
                    }
                }
                .padding(.top, AppTheme.Spacing.md)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func messageBubble(_ message: AIChatMessage) -> some View {
        HStack {
            if message.role == .user { Spacer(minLength: 40) }
            Group {
                if message.isPending {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: AppTheme.Colors.accent))
                        .padding(AppTheme.Spacing.md)
                } else {
                    Text(message.text)
                        .font(AppTheme.Typography.body)
                        .foregroundColor(message.role == .user ? .white : AppTheme.Colors.textPrimary)
                        .padding(.horizontal, AppTheme.Spacing.md)
                        .padding(.vertical, AppTheme.Spacing.sm)
                        .textSelection(.enabled)
                }
            }
            .background(message.role == .user ? AppTheme.Colors.accent : AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.lg)
            if message.role == .assistant { Spacer(minLength: 40) }
        }
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            TextField(LocalizedStringKey("ai.input.placeholder"), text: $input, axis: .vertical)
                .lineLimit(1...4)
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.vertical, AppTheme.Spacing.sm)
                .background(AppTheme.Colors.surface)
                .cornerRadius(AppTheme.CornerRadius.lg)
                .focused($inputFocused)
                .disabled(!aiAssistant.isAvailable)

            Button {
                send(input)
            } label: {
                Image(systemName: aiAssistant.isResponding ? "ellipsis" : "arrow.up.circle.fill")
                    .font(.system(size: 30))
                    .foregroundColor(canSend ? AppTheme.Colors.accent : AppTheme.Colors.textDisabled)
            }
            .disabled(!canSend)
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.background)
        .overlay(Rectangle().fill(AppTheme.Colors.border).frame(height: 1), alignment: .top)
    }

    private var canSend: Bool {
        aiAssistant.isAvailable
        && !aiAssistant.isResponding
        && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Unavailable Banner

    private func unavailableBanner(_ reasonKey: String) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(AppTheme.Colors.alert)
            Text(LocalizedStringKey("ai.unavailable.\(reasonKey)"))
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
    }

    // MARK: - Send

    private func send(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, aiAssistant.isAvailable, !aiAssistant.isResponding else { return }

        input = ""
        inputFocused = false
        messages.append(AIChatMessage(role: .user, text: question))
        let pending = AIChatMessage(role: .assistant, text: "", isPending: true)
        messages.append(pending)
        let pendingId = pending.id

        Task {
            let reply = await aiAssistant.answer(question: question, grounding: grounding)
            if let idx = messages.firstIndex(where: { $0.id == pendingId }) {
                messages[idx].text = reply
                messages[idx].isPending = false
            }
        }
    }
}
