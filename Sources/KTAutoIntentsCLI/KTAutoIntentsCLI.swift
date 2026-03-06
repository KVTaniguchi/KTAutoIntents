import ArgumentParser

/// KTAutoIntentsCLI — Auto-generate App Intents for SwiftData models using AI.
///
/// Run `KTAutoIntentsCLI --help` for usage.
@main
struct KTAutoIntentsCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "KTAutoIntentsCLI",
        abstract: "AI-powered App Intent generator for SwiftData models.",
        discussion: """
        Scans your Swift source files for @Model classes that conform to
        AutoIntentable, sends each model's schema to an LLM, and writes
        production-quality App Intent Swift files to the output directory.

        SETUP
          1. Add KTAutoIntents as a Swift Package dependency.
          2. Conform your @Model types to AutoIntentable.
          3. Export an API key:
               export GEMINI_API_KEY=<your-key>
             or
               export OPENAI_API_KEY=<your-key>
          4. Run the generator:
               swift run KTAutoIntentsCLI generate \\
                 --path ./MyApp/Models \\
                 --output ./MyApp/GeneratedIntents
          5. Add the generated .swift files to your Xcode target.
          6. In your App entry point, call:
               IntentConfiguration.shared.register {
                   try ModelContainer(for: YourModel.self)
               }
        """,
        subcommands: [GenerateCommand.self],
        defaultSubcommand: GenerateCommand.self
    )
}
