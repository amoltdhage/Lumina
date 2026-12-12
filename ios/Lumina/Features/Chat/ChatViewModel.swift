import Foundation
import LuminaKit

struct ChatMessage: Identifiable, Hashable {
    let id = UUID()
    let isUser: Bool
    var text: String
    let citations: [Citation]
    let confidence: Float?
    let modelName: String?
    let latencyMs: Int?
    let questionText: String
    var isSavedSynthesis: Bool = false
}

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isStreaming: Bool = false

    func send(question: String, model: LocalLLMModel, store: LuminaStore) {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isStreaming else { return }

        inputText = ""
        messages.append(
            ChatMessage(
                isUser: true,
                text: trimmed,
                citations: [],
                confidence: nil,
                modelName: nil,
                latencyMs: nil,
                questionText: trimmed
            )
        )

        isStreaming = true
        let response = store.ask(trimmed, model: model)
        let placeholder = ChatMessage(
            isUser: false,
            text: "",
            citations: response.citations,
            confidence: response.confidence,
            modelName: response.modelName,
            latencyMs: response.latencyMs,
            questionText: trimmed
        )
        messages.append(placeholder)
        let messageIndex = messages.count - 1

        // Smooth local token stream (30ms/chunk)
        let words = response.answer.split(separator: " ").map(String.init)
        Task {
            var current = ""
            for word in words {
                current += (current.isEmpty ? "" : " ") + word
                if messageIndex < messages.count {
                    messages[messageIndex].text = current
                }
                try? await Task.sleep(nanoseconds: 24_000_000)
            }
            isStreaming = false
        }
    }

    func saveSynthesis(at index: Int, store: LuminaStore) {
        guard index < messages.count else { return }
        let msg = messages[index]
        guard !msg.isUser, !msg.isSavedSynthesis else { return }
        _ = store.saveSynthesis(question: msg.questionText, answer: msg.text, citations: msg.citations)
        messages[index].isSavedSynthesis = true
    }
}
