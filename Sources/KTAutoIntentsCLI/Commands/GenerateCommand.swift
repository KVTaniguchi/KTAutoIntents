import ArgumentParser
import Foundation
import KTAutoIntentsGenerator

/// The `generate` subcommand — the primary entry point for intent generation.
struct GenerateCommand: AsyncParsableCommand {

    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Scan Swift source files and generate App Intents for @Model types."
    )

    // MARK: - Arguments

    @Option(
        name: [.customShort("p"), .customLong("path")],
        help: "Path to the directory containing your SwiftData @Model source files.",
        transform: { URL(fileURLWithPath: $0) }
    )
    var modelPath: URL

    @Option(
        name: [.customShort("o"), .customLong("output")],
        help: "Directory where generated *Intents.swift files will be written.",
        transform: { URL(fileURLWithPath: $0) }
    )
    var outputPath: URL = URL(fileURLWithPath: "GeneratedIntents")

    @Option(
        name: .customLong("provider"),
        help: "LLM provider to use: gemini (default) or openai."
    )
    var providerRaw: String = "gemini"

    @Option(
        name: .customLong("model"),
        help: "LLM model name override (e.g. gemini-2.0-flash, gpt-4o)."
    )
    var llmModel: String? = nil

    @Flag(
        name: .customLong("dry-run"),
        help: "Print the LLM prompts without calling the API or writing files."
    )
    var dryRun: Bool = false

    @Flag(
        name: .customLong("skip-validation"),
        help: "Skip swiftc syntax validation of the generated code."
    )
    var skipValidation: Bool = false

    // MARK: - Run

    mutating func run() async throws {
        // Resolve LLM provider
        guard let provider = LLMProvider(rawValue: providerRaw.lowercased()) else {
            let known = LLMProvider.allCases.map(\.rawValue).joined(separator: ", ")
            throw ValidationError("Unknown provider '\(providerRaw)'. Choose one of: \(known)")
        }

        printHeader()

        // 1. Parse source files
        print("🔍 Scanning: \(modelPath.path)")
        let parser = SwiftModelParser()
        let models = try parser.parseModels(in: modelPath)

        guard !models.isEmpty else {
            print("⚠️  No @Model classes found in \(modelPath.path)")
            print("   Make sure your models conform to AutoIntentable.")
            return
        }

        print("   Found \(models.count) model(s): \(models.map(\.className).joined(separator: ", "))")

        let promptBuilder = PromptBuilder()

        if dryRun {
            // Print prompts and exit without calling the LLM
            for model in models {
                print("\n── Prompt for \(model.className) ──────────────────────────")
                print(promptBuilder.buildUserPrompt(for: model))
            }
            return
        }

        // 2. Build LLM client
        print("\n🤖 Provider: \(provider.rawValue) / \(llmModel ?? provider.defaultModel)")
        let llmClient = try makeLLMClient(provider: provider, model: llmModel)

        // 3. Generate and write one file per model
        let generator = IntentCodeGenerator(llmClient: llmClient, promptBuilder: promptBuilder)
        let writer = FileWriter()

        print("📝 Output: \(outputPath.path)\n")

        var successCount = 0
        for model in models {
            print("   Generating intents for \(model.className)…", terminator: "")
            fflush(stdout)

            do {
                let source = try await generator.generate(
                    for: model,
                    validateSyntax: !skipValidation
                )
                let url = try writer.write(source: source, for: model.className, to: outputPath)
                print(" ✅ \(url.lastPathComponent)")
                successCount += 1
            } catch {
                print(" ❌")
                printError("Failed for \(model.className): \(error.localizedDescription)")
            }
        }

        print("\n🎉 Done. \(successCount)/\(models.count) file(s) generated in \(outputPath.path)")
        print("\nNext steps:")
        print("  1. Add the generated .swift files to your Xcode target.")
        print("  2. In your App entry point, register an IntentConfiguration:")
        print("     IntentConfiguration.shared.register { try ModelContainer(for: …) }")
    }

    // MARK: - Helpers

    private func printHeader() {
        print("""
        ┌─────────────────────────────────────────────┐
        │  KTAutoIntents — App Intent Generator        │
        │  https://github.com/ktaniguchi/KTAutoIntents │
        └─────────────────────────────────────────────┘
        """)
    }

    private func printError(_ message: String) {
        var stderr = FileHandle.standardError
        print("   ERROR: \(message)", to: &stderr)
    }
}

// MARK: - TextOutputStream for stderr

extension FileHandle: @retroactive TextOutputStream {
    public func write(_ string: String) {
        guard let data = string.data(using: .utf8) else { return }
        self.write(data)
    }
}
