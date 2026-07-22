import Foundation

/// Facade over a set of registered AI providers, mirroring `GitPont`.
/// Register providers once, then complete requests by provider ID with a
/// user-supplied credential (bring-your-own-key).
public struct AIPont: Sendable {
    public let providers: [any AIProvider]
    public let httpClient: HTTPClient

    public init(providers: [any AIProvider], httpClient: HTTPClient = URLSessionHTTPClient()) {
        self.providers = providers
        self.httpClient = httpClient
    }

    public var descriptors: [AIProviderDescriptor] {
        providers.map(\.descriptor)
    }

    public func provider(id: String) -> (any AIProvider)? {
        providers.first { $0.descriptor.id == id }
    }

    public func descriptor(id: String) -> AIProviderDescriptor? {
        provider(id: id)?.descriptor
    }

    public func complete(
        providerID: String,
        request: AICompletionRequest,
        credential: AICredential
    ) async throws -> AICompletionResponse {
        guard let provider = provider(id: providerID) else {
            throw AIPontError.unknownProvider(providerID)
        }

        guard !credential.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIPontError.missingAPIKey(provider: provider.descriptor.displayName)
        }

        var resolvedRequest = request
        if resolvedRequest.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            resolvedRequest.model = provider.descriptor.defaultModelID
        }

        return try await provider.complete(resolvedRequest, credential: credential, http: httpClient)
    }
}
