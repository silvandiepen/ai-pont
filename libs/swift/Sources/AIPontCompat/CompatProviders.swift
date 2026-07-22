import AIPontCore
import Foundation

/// Ready-made descriptors for popular OpenAI-compatible providers.
/// Model catalogs are a curated snapshot — settings UIs should tolerate
/// unknown model IDs so users can follow provider releases.
public enum AIPontCompatProviders {
    public static func deepSeek() -> OpenAICompatibleProvider {
        OpenAICompatibleProvider(
            descriptor: AIProviderDescriptor(
                id: "deepseek",
                displayName: "DeepSeek",
                keyHelp: "Use a DeepSeek API key from platform.deepseek.com.",
                models: [
                    AIModel(id: "deepseek-chat", displayName: "DeepSeek Chat"),
                    AIModel(id: "deepseek-reasoner", displayName: "DeepSeek Reasoner")
                ],
                defaultModelID: "deepseek-chat"
            ),
            baseURL: URL(string: "https://api.deepseek.com/v1")!
        )
    }

    public static func qwen() -> OpenAICompatibleProvider {
        OpenAICompatibleProvider(
            descriptor: AIProviderDescriptor(
                id: "qwen",
                displayName: "Qwen",
                keyHelp: "Use an Alibaba Cloud Model Studio (DashScope) API key.",
                models: [
                    AIModel(id: "qwen-max", displayName: "Qwen Max"),
                    AIModel(id: "qwen-plus", displayName: "Qwen Plus"),
                    AIModel(id: "qwen-flash", displayName: "Qwen Flash")
                ],
                defaultModelID: "qwen-plus"
            ),
            baseURL: URL(string: "https://dashscope-intl.aliyuncs.com/compatible-mode/v1")!
        )
    }

    public static func moonshot() -> OpenAICompatibleProvider {
        OpenAICompatibleProvider(
            descriptor: AIProviderDescriptor(
                id: "moonshot",
                displayName: "Moonshot Kimi",
                keyHelp: "Use a Moonshot API key from platform.moonshot.ai.",
                models: [
                    AIModel(id: "kimi-k2-turbo-preview", displayName: "Kimi K2 Turbo"),
                    AIModel(id: "kimi-k2-thinking", displayName: "Kimi K2 Thinking")
                ],
                defaultModelID: "kimi-k2-turbo-preview"
            ),
            baseURL: URL(string: "https://api.moonshot.ai/v1")!
        )
    }

    public static func zhipu() -> OpenAICompatibleProvider {
        OpenAICompatibleProvider(
            descriptor: AIProviderDescriptor(
                id: "zhipu",
                displayName: "Z.ai GLM",
                keyHelp: "Use a Z.ai API key from z.ai.",
                models: [
                    AIModel(id: "glm-4.6", displayName: "GLM-4.6"),
                    AIModel(id: "glm-4.5-air", displayName: "GLM-4.5 Air")
                ],
                defaultModelID: "glm-4.6"
            ),
            baseURL: URL(string: "https://api.z.ai/api/paas/v4")!
        )
    }
}
