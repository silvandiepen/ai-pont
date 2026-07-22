import AIPontCore
import Foundation

/// Anthropic Messages API provider (`POST /v1/messages`).
public struct AnthropicProvider: AIProvider {
    public static let defaultBaseURL = URL(string: "https://api.anthropic.com")!

    public let descriptor: AIProviderDescriptor

    public init(descriptor: AIProviderDescriptor = AnthropicProvider.standardDescriptor) {
        self.descriptor = descriptor
    }

    public static let standardDescriptor = AIProviderDescriptor(
        id: "anthropic",
        displayName: "Anthropic",
        keyHelp: "Use an Anthropic API key from console.anthropic.com.",
        models: [
            AIModel(id: "claude-opus-4-8", displayName: "Claude Opus 4.8"),
            AIModel(id: "claude-sonnet-5", displayName: "Claude Sonnet 5"),
            AIModel(id: "claude-haiku-4-5", displayName: "Claude Haiku 4.5")
        ],
        defaultModelID: "claude-opus-4-8"
    )

    public func complete(
        _ request: AICompletionRequest,
        credential: AICredential,
        http: HTTPClient
    ) async throws -> AICompletionResponse {
        let baseURL = credential.baseURL ?? Self.defaultBaseURL
        let endpoint = baseURL.appendingPathComponent("v1/messages")

        let body = try JSONEncoder().encode(RequestBody(
            model: request.model,
            maxTokens: request.maxOutputTokens,
            system: request.system,
            messages: [.init(role: "user", content: request.userText)]
        ))

        let response = try await http.send(HTTPRequest(
            method: "POST",
            url: endpoint,
            headers: [
                "Content-Type": "application/json",
                "x-api-key": credential.apiKey,
                "anthropic-version": "2023-06-01"
            ],
            body: body
        ))

        guard (200..<300).contains(response.statusCode) else {
            let apiError = try? JSONDecoder().decode(ErrorResponse.self, from: response.body)
            throw AIPontError.requestFailed(
                provider: descriptor.displayName,
                message: apiError?.error.message ?? "\(descriptor.displayName) request failed with HTTP \(response.statusCode)."
            )
        }

        guard let decoded = try? JSONDecoder().decode(ResponseBody.self, from: response.body) else {
            throw AIPontError.invalidResponse(provider: descriptor.displayName)
        }

        if decoded.stopReason == "refusal" {
            throw AIPontError.refused(provider: descriptor.displayName)
        }

        let text = decoded.content
            .filter { $0.type == "text" }
            .compactMap(\.text)
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !text.isEmpty else {
            throw AIPontError.emptyOutput(provider: descriptor.displayName)
        }

        return AICompletionResponse(text: text)
    }

    private struct RequestBody: Encodable {
        var model: String
        var maxTokens: Int
        var system: String
        var messages: [Message]

        private enum CodingKeys: String, CodingKey {
            case model
            case maxTokens = "max_tokens"
            case system
            case messages
        }
    }

    private struct Message: Encodable {
        var role: String
        var content: String
    }

    private struct ResponseBody: Decodable {
        var content: [ContentBlock]
        var stopReason: String?

        private enum CodingKeys: String, CodingKey {
            case content
            case stopReason = "stop_reason"
        }
    }

    private struct ContentBlock: Decodable {
        var type: String
        var text: String?
    }

    private struct ErrorResponse: Decodable {
        var error: APIError
    }

    private struct APIError: Decodable {
        var message: String
    }
}
