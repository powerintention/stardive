import Foundation
import StardiveProtocol

/// One streamed chat-completions reply, assembled from its SSE `data:` payloads: actions as
/// their lines complete, then the timing.
///
/// Answer text comes from `choices[].delta.content`. Reasoning text, in `delta.reasoning` or
/// `delta.reasoning_content`, counts as the first token but is never parsed for actions. A reply
/// without any action is an error: the prompt asks for at least one, and an empty answer would
/// only make the caller ask again.
struct ChatCompletionsReply {
    private let decoder = JSONDecoder()
    private var parser = ActionLineParser()
    private var scoreBuffer = ""
    private var minimum: Int?

    init(minimum: Int? = nil) { self.minimum = minimum }

    private mutating func validated(_ content: String) throws -> String {
        guard let minimum else { return content }
        scoreBuffer += content
        guard let end = scoreBuffer.firstIndex(where: { $0.isNewline }) else {
            if scoreBuffer.count > 80 { throw ActionModelError.badReply("Score de confiance absent.") }
            return ""
        }
        let fields = scoreBuffer[..<end].split(whereSeparator: { $0.isWhitespace })
        guard fields.count == 2, fields[0].lowercased() == "confidence",
              let score = Double(fields[1]), score.isFinite, (0...1).contains(score),
              (1...100).contains(minimum) else {
            throw ActionModelError.badReply("Score de confiance absent ou invalide. Action bloquée.")
        }
        guard score >= Double(minimum) / 100 else {
            throw ActionModelError.badReply("Confiance estimée \(score) inférieure au seuil de \(minimum) %. Reformulez.")
        }
        self.minimum = nil
        defer { scoreBuffer = "" }
        return String(scoreBuffer[scoreBuffer.index(after: end)...])
    }
    private var receivedPayload = false
    private var firstToken: Duration?
    private var firstAction: Duration?
    private var promptTokens = 0
    private var completionTokens = 0
    private var finishReason: String?
    /// The start of the answer text, for errors about it.
    private var answerStart = ""
    /// Whether the endpoint sent `[DONE]`, after which nothing more belongs to the reply.
    private(set) var isComplete = false

    /// Handles one payload that arrived `elapsed` after the request was sent and returns the
    /// actions whose lines it completed.
    mutating func receive(_ payload: String, at elapsed: Duration) throws -> [Action] {
        receivedPayload = true
        if payload.trimmingCharacters(in: .whitespaces) == "[DONE]" {
            isComplete = true
            return []
        }
        let chunk: Chunk
        do {
            chunk = try decoder.decode(Chunk.self, from: Data(payload.utf8))
        } catch {
            throw ActionModelError.badReply("the stream sent something that is not a chat-completions chunk: \(payload.prefix(200))")
        }
        if let failure = chunk.error {
            throw failure.code == 429
                ? ActionModelError.rateLimited(retryAfter: nil, message: failure.message)
                : ActionModelError.badReply("the endpoint reported an error in the stream: \(failure.message)")
        }
        if let usage = chunk.usage {
            promptTokens = usage.promptTokens ?? promptTokens
            completionTokens = usage.completionTokens ?? completionTokens
        }
        var actions: [Action] = []
        for choice in chunk.choices ?? [] {
            if let reason = choice.finishReason { finishReason = reason }
            let content = choice.delta?.content ?? ""
            let reasoning = choice.delta?.reasoning ?? choice.delta?.reasoningContent ?? ""
            if firstToken == nil, !content.isEmpty || !reasoning.isEmpty { firstToken = elapsed }
            if answerStart.count < 200 { answerStart += content.prefix(200 - answerStart.count) }
            let accepted = try validated(content)
            actions += parser.feed(accepted)
        }
        if firstAction == nil, !actions.isEmpty { firstAction = elapsed }
        return actions
    }

    /// Ends the reply when the stream closes or sends `[DONE]`, `elapsed` after the request was
    /// sent. Returns the actions on the final unterminated line, if any, and the timing.
    ///
    /// A reply cut off by the token limit keeps the actions already emitted but drops its
    /// unfinished last line. This throws `ActionModelError.badReply` when the reply held no
    /// action at all, or the stream closed without `[DONE]` or a finish reason.
    mutating func finish(at elapsed: Duration) throws -> (actions: [Action], timing: ModelTiming) {
        guard receivedPayload else {
            throw ActionModelError.badReply("the endpoint closed the stream without sending any data")
        }
        var actions: [Action] = []
        if finishReason == "length" {
            guard firstAction != nil else {
                throw ActionModelError.badReply("the token limit (max_tokens) ended the reply before any action")
            }
        } else {
            guard isComplete || finishReason != nil else {
                throw ActionModelError.badReply("the stream ended before the reply was complete")
            }
            guard minimum == nil else { throw ActionModelError.badReply("Score de confiance absent. Action bloquée.") }
            actions = parser.finish()
            if !actions.isEmpty, firstAction == nil { firstAction = elapsed }
            guard firstAction != nil else {
                let answer = answerStart.trimmingCharacters(in: .whitespacesAndNewlines)
                throw ActionModelError.badReply(answer.isEmpty ? "the model's answer was empty" : "the model's answer held no action: \(answer)")
            }
        }
        let timing = ModelTiming(
            firstTokenMs: milliseconds(firstToken ?? elapsed),
            firstActionMs: milliseconds(firstAction ?? elapsed),
            totalMs: milliseconds(elapsed),
            promptTokens: promptTokens,
            completionTokens: completionTokens
        )
        return (actions, timing)
    }

    private func milliseconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15
    }
}

/// The parts of a streamed chat-completions chunk that matter here.
private struct Chunk: Decodable {
    struct Choice: Decodable {
        var delta: Delta?
        var finishReason: String?

        enum CodingKeys: String, CodingKey {
            case delta
            case finishReason = "finish_reason"
        }
    }

    struct Delta: Decodable {
        var content: String?
        var reasoning: String?
        var reasoningContent: String?

        enum CodingKeys: String, CodingKey {
            case content, reasoning
            case reasoningContent = "reasoning_content"
        }
    }

    struct Usage: Decodable {
        var promptTokens: Int?
        var completionTokens: Int?

        enum CodingKeys: String, CodingKey {
            case promptTokens = "prompt_tokens"
            case completionTokens = "completion_tokens"
        }
    }

    var choices: [Choice]?
    var usage: Usage?
    var error: StreamFailure?
}

/// An error object sent inside the stream: `{"error": {"message": "...", "code": 429}}`, or
/// just `{"error": "..."}`.
private struct StreamFailure: Decodable {
    var message: String
    var code: Int?

    private enum CodingKeys: String, CodingKey { case message, code }

    init(from decoder: Decoder) throws {
        if let text = try? decoder.singleValueContainer().decode(String.self) {
            message = text
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        message = try container.decodeIfPresent(String.self, forKey: .message) ?? "no message"
        code = (try? container.decodeIfPresent(Int.self, forKey: .code))
            ?? (try? container.decodeIfPresent(String.self, forKey: .code)).flatMap { $0.flatMap(Int.init) }
    }
}
