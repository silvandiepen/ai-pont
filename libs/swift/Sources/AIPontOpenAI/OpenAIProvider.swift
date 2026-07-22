import AIPontCore
import Foundation

/// OpenAI Responses API provider (`POST /v1/responses`).
public struct OpenAIProvider: AIProvider {
    public static let defaultBaseURL = URL(string: "https://api.openai.com")!

    public let descriptor: AIProviderDescriptor

    public init(descriptor: AIProviderDescriptor = OpenAIProvider.standardDescriptor) {
        self.descriptor = descriptor
    }

    public static let standardDescriptor = AIProviderDescriptor(
        id: "openai",
        displayName: "OpenAI",
        keyHelp: "Use an OpenAI API key from platform.openai.com.",
        models: [
            AIModel(id: "gpt-5.5", displayName: "GPT-5.5"),
            AIModel(id: "gpt-5.4", displayName: "GPT-5.4"),
            AIModel(id: "gpt-5.4-mini", displayName: "GPT-5.4 mini"),
            AIModel(id: "gpt-5.4-nano", displayName: "GPT-5.4 nano"),
            AIModel(id: "gpt-4.1", displayName: "GPT-4.1"),
            AIModel(id: "gpt-4.1-mini", displayName: "GPT-4.1 mini")
        ],
        defaultModelID: "gpt-5.4-mini"
    )

    public func complete(
        _ request: AICompletionRequest,
        credential: AICredential,
        http: HTTPClient
    ) async throws -> AICompletionResponse {
        let baseURL = credential.baseURL ?? Self.defaultBaseURL
        let endpoint = baseURL.appendingPathComponent("v1/responses")

        let body = try JSONEncoder().encode(RequestBody(
            model: request.model,
            input: [
                .init(role: "system", content: [.init(type: "input_text", text: request.system)]),
                .init(role: "user", content: [.init(type: "input_text", text: request.userText)])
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

        let text = decoded.textOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw AIPontError.emptyOutput(provider: descriptor.displayName)
        }

        return AICompletionResponse(text: text)
    }

    private struct RequestBody: Encodable {
        var model: String
        var input: [Message]
    }

    private struct Message: Encodable {
        var role: String
        var content: [Content]
    }

    private struct Content: Encodable {
        var type: String
        var text: String
    }

    private struct ResponseBody: Decodable {
        var outputText: String?
        var output: [OutputItem]?

        var textOutput: String {
            if let outputText, !outputText.isEmpty {
                return outputText
            }

            return (output ?? [])
                .flatMap { $0.content ?? [] }
                .compactMap(\.text)
                .joined(separator: "\n")
        }

        private enum CodingKeys: String, CodingKey {
            case outputText = "output_text"
            case output
        }
    }

    private struct OutputItem: Decodable {
        var content: [OutputContent]?
    }

    private struct OutputContent: Decodable {
        var text: String?
    }

    private struct ErrorResponse: Decodable {
        var error: APIError
    }

    private struct APIError: Decodable {
        var message: String
    }
}
