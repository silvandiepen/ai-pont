import Foundation

/// A selectable model offered by a provider.
public struct AIModel: Identifiable, Hashable, Sendable {
    public let id: String
    public let displayName: String

    public init(id: String, displayName: String) {
        self.id = id
        self.displayName = displayName
    }
}

/// Static description of a provider: identity, key guidance, and model catalog.
/// The descriptor is what settings UIs render; the matching `AIProvider`
/// implementation is what executes requests.
public struct AIProviderDescriptor: Identifiable, Hashable, Sendable {
    public let id: String
    public let displayName: String
    public let keyHelp: String
    public let models: [AIModel]
    public let defaultModelID: String

    public init(id: String, displayName: String, keyHelp: String, models: [AIModel], defaultModelID: String) {
        self.id = id
        self.displayName = displayName
        self.keyHelp = keyHelp
        self.models = models
        self.defaultModelID = defaultModelID
    }

    public func displayName(forModelID modelID: String) -> String {
        models.first { $0.id == modelID }?.displayName ?? modelID
    }
}

/// A user-provided credential for a provider. `baseURL` overrides the
/// provider's default endpoint for self-hosted or regional gateways.
public struct AICredential: Sendable {
    public var apiKey: String
    public var baseURL: URL?

    public init(apiKey: String, baseURL: URL? = nil) {
        self.apiKey = apiKey
        self.baseURL = baseURL
    }
}

/// A single system+user text completion request. This is deliberately the
/// smallest shape that covers BYOK text actions; providers map it onto their
/// own wire format.
public struct AICompletionRequest: Sendable {
    public var model: String
    public var system: String
    public var userText: String
    public var maxOutputTokens: Int

    public init(model: String, system: String, userText: String, maxOutputTokens: Int = 16000) {
        self.model = model
        self.system = system
        self.userText = userText
        self.maxOutputTokens = maxOutputTokens
    }
}

public struct AICompletionResponse: Sendable {
    public var text: String

    public init(text: String) {
        self.text = text
    }
}
