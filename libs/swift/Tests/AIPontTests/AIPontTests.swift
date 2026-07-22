import AIPontAnthropic
import AIPontCompat
import AIPontCore
import AIPontOpenAI
import Foundation
import XCTest

final class AIPontTests: XCTestCase {

    // MARK: - Facade

    func testCompleteRejectsUnknownProvider() async {
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: FakeHTTPClient(responses: []))

        do {
            _ = try await pont.complete(
                providerID: "nope",
                request: AICompletionRequest(model: "m", system: "s", userText: "u"),
                credential: AICredential(apiKey: "key")
            )
            XCTFail("Expected unknownProvider")
        } catch let error as AIPontError {
            XCTAssertEqual(error, .unknownProvider("nope"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testCompleteRejectsMissingAPIKeyBeforeAnyRequest() async {
        let http = FakeHTTPClient(responses: [])
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: http)

        do {
            _ = try await pont.complete(
                providerID: "anthropic",
                request: AICompletionRequest(model: "claude-opus-4-8", system: "s", userText: "u"),
                credential: AICredential(apiKey: "   ")
            )
            XCTFail("Expected missingAPIKey")
        } catch let error as AIPontError {
            XCTAssertEqual(error, .missingAPIKey(provider: "Anthropic"))
            let requests = await http.requests
            XCTAssertTrue(requests.isEmpty, "No network request should be made without a key")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testCompleteFillsInProviderDefaultModel() async throws {
        let http = FakeHTTPClient(responses: [
            .success(anthropicBody(text: "Hello"))
        ])
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: http)

        _ = try await pont.complete(
            providerID: "anthropic",
            request: AICompletionRequest(model: "  ", system: "s", userText: "u"),
            credential: AICredential(apiKey: "key")
        )

        let sentRequests = await http.requests
        let body = try XCTUnwrap(sentRequests.first?.body)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "claude-opus-4-8")
    }

    // MARK: - Anthropic adapter

    func testAnthropicRequestShapeAndResponseParsing() async throws {
        let http = FakeHTTPClient(responses: [.success(anthropicBody(text: "Improved text"))])
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: http)

        let response = try await pont.complete(
            providerID: "anthropic",
            request: AICompletionRequest(model: "claude-sonnet-5", system: "Be helpful", userText: "Fix this"),
            credential: AICredential(apiKey: "sk-ant-test")
        )

        XCTAssertEqual(response.text, "Improved text")

        let sentRequests = await http.requests
        let request = try XCTUnwrap(sentRequests.first)
        XCTAssertEqual(request.url.absoluteString, "https://api.anthropic.com/v1/messages")
        XCTAssertEqual(request.headers["x-api-key"], "sk-ant-test")
        XCTAssertEqual(request.headers["anthropic-version"], "2023-06-01")

        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.body)) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "claude-sonnet-5")
        XCTAssertEqual(json["system"] as? String, "Be helpful")
        XCTAssertEqual(json["max_tokens"] as? Int, 16000)
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages.first?["role"] as? String, "user")
        XCTAssertNil(json["temperature"], "Sampling parameters must not be sent")
    }

    func testAnthropicSkipsThinkingBlocksInOutput() async throws {
        let body = """
        {"content": [{"type": "thinking", "thinking": ""}, {"type": "text", "text": "Answer"}], "stop_reason": "end_turn"}
        """
        let http = FakeHTTPClient(responses: [.success(Data(body.utf8))])
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: http)

        let response = try await pont.complete(
            providerID: "anthropic",
            request: AICompletionRequest(model: "claude-opus-4-8", system: "s", userText: "u"),
            credential: AICredential(apiKey: "key")
        )

        XCTAssertEqual(response.text, "Answer")
    }

    func testAnthropicRefusalStopReasonSurfacesAsRefused() async {
        let body = """
        {"content": [], "stop_reason": "refusal"}
        """
        let http = FakeHTTPClient(responses: [.success(Data(body.utf8))])
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: http)

        do {
            _ = try await pont.complete(
                providerID: "anthropic",
                request: AICompletionRequest(model: "claude-opus-4-8", system: "s", userText: "u"),
                credential: AICredential(apiKey: "key")
            )
            XCTFail("Expected refused")
        } catch let error as AIPontError {
            XCTAssertEqual(error, .refused(provider: "Anthropic"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testAnthropicErrorMessageIsSurfaced() async {
        let body = """
        {"type": "error", "error": {"type": "invalid_request_error", "message": "max_tokens is too large"}}
        """
        let http = FakeHTTPClient(responses: [.failure(400, Data(body.utf8))])
        let pont = AIPont(providers: [AnthropicProvider()], httpClient: http)

        do {
            _ = try await pont.complete(
                providerID: "anthropic",
                request: AICompletionRequest(model: "claude-opus-4-8", system: "s", userText: "u"),
                credential: AICredential(apiKey: "key")
            )
            XCTFail("Expected requestFailed")
        } catch let error as AIPontError {
            XCTAssertEqual(error, .requestFailed(provider: "Anthropic", message: "max_tokens is too large"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - OpenAI adapter

    func testOpenAIRequestShapeAndResponseParsing() async throws {
        let body = """
        {"output_text": "Result text"}
        """
        let http = FakeHTTPClient(responses: [.success(Data(body.utf8))])
        let pont = AIPont(providers: [OpenAIProvider()], httpClient: http)

        let response = try await pont.complete(
            providerID: "openai",
            request: AICompletionRequest(model: "gpt-5.4-mini", system: "Be helpful", userText: "Fix this"),
            credential: AICredential(apiKey: "sk-test")
        )

        XCTAssertEqual(response.text, "Result text")

        let sentRequests = await http.requests
        let request = try XCTUnwrap(sentRequests.first)
        XCTAssertEqual(request.url.absoluteString, "https://api.openai.com/v1/responses")
        XCTAssertEqual(request.headers["Authorization"], "Bearer sk-test")
    }

    // MARK: - OpenAI-compatible adapter

    func testCompatProviderTargetsChatCompletionsWithBearerAuth() async throws {
        let body = """
        {"choices": [{"message": {"role": "assistant", "content": "你好"}}]}
        """
        let http = FakeHTTPClient(responses: [.success(Data(body.utf8))])
        let pont = AIPont(providers: [AIPontCompatProviders.deepSeek()], httpClient: http)

        let response = try await pont.complete(
            providerID: "deepseek",
            request: AICompletionRequest(model: "deepseek-chat", system: "Be helpful", userText: "Hello"),
            credential: AICredential(apiKey: "ds-key")
        )

        XCTAssertEqual(response.text, "你好")

        let sentRequests = await http.requests
        let request = try XCTUnwrap(sentRequests.first)
        XCTAssertEqual(request.url.absoluteString, "https://api.deepseek.com/v1/chat/completions")
        XCTAssertEqual(request.headers["Authorization"], "Bearer ds-key")

        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.body)) as? [String: Any])
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.map { $0["role"] as? String }, ["system", "user"])
    }

    func testCompatProviderHonorsBaseURLOverride() async throws {
        let body = """
        {"choices": [{"message": {"content": "ok"}}]}
        """
        let http = FakeHTTPClient(responses: [.success(Data(body.utf8))])
        let pont = AIPont(providers: [AIPontCompatProviders.qwen()], httpClient: http)

        _ = try await pont.complete(
            providerID: "qwen",
            request: AICompletionRequest(model: "qwen-plus", system: "s", userText: "u"),
            credential: AICredential(apiKey: "key", baseURL: URL(string: "https://dashscope.aliyuncs.com/compatible-mode/v1")!)
        )

        let sentRequests = await http.requests
        let request = try XCTUnwrap(sentRequests.first)
        XCTAssertEqual(
            request.url.absoluteString,
            "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"
        )
    }

    func testStandardRegistryHasUniqueProviderIDs() {
        let providers: [any AIProvider] = [
            OpenAIProvider(),
            AnthropicProvider(),
            AIPontCompatProviders.deepSeek(),
            AIPontCompatProviders.qwen(),
            AIPontCompatProviders.moonshot(),
            AIPontCompatProviders.zhipu()
        ]
        let ids = providers.map(\.descriptor.id)
        XCTAssertEqual(Set(ids).count, ids.count)
    }

    // MARK: - Helpers

    private func anthropicBody(text: String) -> Data {
        Data("""
        {"content": [{"type": "text", "text": "\(text)"}], "stop_reason": "end_turn"}
        """.utf8)
    }
}

// MARK: - Test doubles

enum FakeHTTPResult {
    case success(Data)
    case failure(Int, Data)
}

actor FakeHTTPClient: HTTPClient {
    private(set) var requests: [HTTPRequest] = []
    private var queued: [FakeHTTPResult]

    init(responses: [FakeHTTPResult]) {
        self.queued = responses
    }

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        requests.append(request)
        guard !queued.isEmpty else {
            return HTTPResponse(statusCode: 500, body: Data())
        }
        switch queued.removeFirst() {
        case .success(let data):
            return HTTPResponse(statusCode: 200, body: data)
        case .failure(let status, let data):
            return HTTPResponse(statusCode: status, body: data)
        }
    }
}
