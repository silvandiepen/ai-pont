import AIPontCore
import Foundation

/// Generic provider for OpenAI-compatible chat completions endpoints
/// (`POST {base}/chat/completions`). Covers DeepSeek, Qwen, Moonshot Kimi,
/// Z.ai GLM, and any other gateway that speaks this protocol.
public struct OpenAICompatibleProvider: AIProvider {
    public let descriptor: AIProviderDescriptor
    public let baseURL: URL

    public init(descriptor: AIProviderDescriptor, baseURL: URL) {
        self.descriptor = descriptor
        self.baseURL = baseURL
    }

    public func complete(
        _ request: AICompletionRequest,
        credential: AICredential,
        http: HTTPClient
    ) async throws -> AICompletionResponse {
        let endpoint = (credential.baseURL ?? baseURL).appendingPathComponent("chat/completions")

        let body = try JSONEncoder().encode(RequestBody(
            model: request.model,
            maxTokens: request.maxOutputTokens,
            messages: [
                .init(role: "system", content: request.system),
                .init(role: "user", content: request.userText)
            ]
        ))

        let response = try await http.send(HTTPRequest(
            method: "POST",
            url: endpoint,
            headers: [
                "Content-Type": "application/json",
                "Authorization": "Bearer \(credential.apiKey)"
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

        let text = (decoded.choices.first?.message.content ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !text.isEmpty else {
            throw AIPontError.emptyOutput(provider: descriptor.displayName)
        }

        return AICompletionResponse(text: text)
    }

    private struct RequestBody: Encodable {
        var model: String
        var maxTokens: Int
        var messages: [Message]

        private enum CodingKeys: String, CodingKey {
            case model
            case maxTokens = "max_tokens"
            case messages
        }
    }

    private struct Message: Encodable {
        var role: String
        var content: String
    }

    private struct ResponseBody: Decodable {
        var choices: [Choice]
    }

    private struct Choice: Decodable {
        var message: ChoiceMessage
    }

    private struct ChoiceMessage: Decodable {
        var content: String?
    }

    private struct ErrorResponse: Decodable {
        var error: APIError
    }

    private struct APIError: Decodable {
        var message: String
    }
}
