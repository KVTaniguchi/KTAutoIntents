import Foundation

// MARK: - LLMProvider

/// The LLM backend to use for intent generation.
public enum LLMProvider: String, CaseIterable, Sendable {
    case gemini
    case openai

    /// The default model name for each provider.
    public var defaultModel: String {
        switch self {
        case .gemini: return "gemini-2.0-flash"
        case .openai: return "gpt-4o"
        }
    }

    /// The environment variable that holds the API key for this provider.
    public var apiKeyEnvironmentVariable: String {
        switch self {
        case .gemini: return "GEMINI_API_KEY"
        case .openai: return "OPENAI_API_KEY"
        }
    }
}

// MARK: - LLMClientError

public enum LLMClientError: LocalizedError {
    case missingAPIKey(String)
    case networkError(any Error)
    case unexpectedResponseFormat(String)
    case apiError(statusCode: Int, body: String)

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey(let envVar):
            return "Missing API key. Set the \(envVar) environment variable."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unexpectedResponseFormat(let detail):
            return "Unexpected LLM response format: \(detail)"
        case .apiError(let code, let body):
            return "API error \(code): \(body)"
        }
    }
}

// MARK: - LLMClient Protocol

/// Abstraction over different LLM backends.
public protocol LLMClient: Sendable {
    /// Send a prompt and return the raw text response.
    func complete(systemPrompt: String, userPrompt: String) async throws -> String
}

// MARK: - Factory

public extension LLMClient where Self == GeminiLLMClient {
    static func gemini(model: String = LLMProvider.gemini.defaultModel) throws -> GeminiLLMClient {
        guard let key = ProcessInfo.processInfo.environment[LLMProvider.gemini.apiKeyEnvironmentVariable] else {
            throw LLMClientError.missingAPIKey(LLMProvider.gemini.apiKeyEnvironmentVariable)
        }
        return GeminiLLMClient(apiKey: key, model: model)
    }
}

public extension LLMClient where Self == OpenAILLMClient {
    static func openai(model: String = LLMProvider.openai.defaultModel) throws -> OpenAILLMClient {
        guard let key = ProcessInfo.processInfo.environment[LLMProvider.openai.apiKeyEnvironmentVariable] else {
            throw LLMClientError.missingAPIKey(LLMProvider.openai.apiKeyEnvironmentVariable)
        }
        return OpenAILLMClient(apiKey: key, model: model)
    }
}

/// Creates an ``LLMClient`` for the given provider using environment variables for auth.
public func makeLLMClient(provider: LLMProvider, model: String? = nil) throws -> any LLMClient {
    switch provider {
    case .gemini:
        guard let key = ProcessInfo.processInfo.environment[provider.apiKeyEnvironmentVariable] else {
            throw LLMClientError.missingAPIKey(provider.apiKeyEnvironmentVariable)
        }
        return GeminiLLMClient(apiKey: key, model: model ?? provider.defaultModel)
    case .openai:
        guard let key = ProcessInfo.processInfo.environment[provider.apiKeyEnvironmentVariable] else {
            throw LLMClientError.missingAPIKey(provider.apiKeyEnvironmentVariable)
        }
        return OpenAILLMClient(apiKey: key, model: model ?? provider.defaultModel)
    }
}
