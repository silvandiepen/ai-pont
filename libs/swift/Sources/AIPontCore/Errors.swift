import Foundation

public enum AIPontError: LocalizedError, Equatable {
    case missingAPIKey(provider: String)
    case unknownProvider(String)
    case invalidResponse(provider: String)
    case requestFailed(provider: String, message: String)
    case refused(provider: String)
    case emptyOutput(provider: String)

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider):
            "Add a \(provider) API key in Settings before using AI actions."
        case .unknownProvider(let id):
            "No AI provider is registered for \"\(id)\"."
        case .invalidResponse(let provider):
            "\(provider) returned an invalid response."
        case .requestFailed(_, let message):
            message
        case .refused(let provider):
            "\(provider) declined this request."
        case .emptyOutput(let provider):
            "\(provider) returned an empty response."
        }
    }
}
