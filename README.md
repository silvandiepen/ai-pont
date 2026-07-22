# AI Pont

AI Pont is a small bring-your-own-key (BYOK) bridge to multiple AI providers, built as a sibling to [git-pont](../git-pont). Apps register providers once, then run text completions by provider ID with a user-supplied API key. No keys are stored by the library.

## Products

- `AIPontCore` — models, provider protocol, HTTP abstraction, and the `AIPont` facade.
- `AIPontOpenAI` — OpenAI Responses API (`POST /v1/responses`).
- `AIPontAnthropic` — Anthropic Messages API (`POST /v1/messages`).
- `AIPontCompat` — generic OpenAI-compatible chat completions adapter with ready-made descriptors for DeepSeek, Qwen (DashScope), Moonshot Kimi, and Z.ai GLM.

## Usage

```swift
import AIPontAnthropic
import AIPontCompat
import AIPontCore
import AIPontOpenAI

let pont = AIPont(providers: [
    OpenAIProvider(),
    AnthropicProvider(),
    AIPontCompatProviders.deepSeek(),
    AIPontCompatProviders.qwen(),
    AIPontCompatProviders.moonshot(),
    AIPontCompatProviders.zhipu()
])

let response = try await pont.complete(
    providerID: "anthropic",
    request: AICompletionRequest(
        model: "claude-opus-4-8",
        system: "Improve the writing. Return only the revised text.",
        userText: markdown
    ),
    credential: AICredential(apiKey: userKey)
)
```

- Settings UIs render `pont.descriptors` (display name, model catalog, key help).
- `AICredential.baseURL` overrides the default endpoint for regional gateways or self-hosted proxies.
- Model catalogs are curated snapshots — UIs should tolerate unknown model IDs.

## Tests

```sh
swift test
```

All provider adapters are tested against a fake HTTP client; no network access is required.
