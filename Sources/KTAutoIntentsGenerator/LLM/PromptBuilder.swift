import Foundation

/// Builds the system prompt and per-model user prompts sent to the LLM.
///
/// The system prompt instructs the LLM to produce valid Swift 6 App Intent code.
/// The user prompt provides the model schema and suggested search intents.
public struct PromptBuilder: Sendable {

    public init() {}

    // MARK: - System Prompt

    /// The system prompt sent once per LLM session.
    ///
    /// This is carefully engineered to produce compilable, idiomatic Swift 6
    /// App Intent code that integrates with SwiftData.
    public static let systemPrompt: String = """
    You are an expert iOS/Swift developer specialising in App Intents, Siri \
    integration, and SwiftData (iOS 17+). Your task is to generate \
    production-quality, compilable Swift 6 code that implements App Intents \
    for a given SwiftData @Model class.

    OUTPUT FORMAT
    ─────────────
    Output ONLY a single, valid Swift source file.
    • No markdown code fences (no ``` blocks).
    • No prose explanations before or after the code.
    • Only Swift line comments (//) are allowed inside the file.
    • The output must compile as-is when added to an iOS 17+ project that \
    imports AppIntents and SwiftData.

    REQUIRED SECTIONS (in order)
    ─────────────────────────────
    1. IMPORTS
       import AppIntents
       import SwiftData
       import Foundation

    2. MODEL CONTAINER HELPER
       A private extension providing a shared ModelContainer for the model:
       ```
       private extension ModelContainer {
           static let <ModelName>Intents: ModelContainer = {
               try! ModelContainer(for: <ModelName>.self)
           }()
       }
       ```

    3. APPENTITY CONFORMANCE
       Extend the model to conform to AppEntity:
       • static var typeDisplayRepresentation: TypeDisplayRepresentation
       • var displayRepresentation: DisplayRepresentation  (use the most \
    human-readable String property, e.g. name/title)
       • typealias DefaultQuery = <ModelName>EntityQuery

    4. ENTITY QUERY
       A struct conforming to EntityQuery (and EntityPropertyQuery if \
    properties are searchable):
       • entities(for identifiers: [<ModelName>.ID]) -> [<ModelName>]
       • suggestedEntities() -> [<ModelName>]
       All SwiftData operations must be @MainActor.

    5. APP INTENTS (3–7 intents)
       Cover the most natural user queries. Examples:
       • Text search (e.g. "Find Recipe by Name")
       • Boolean filter  (e.g. "Show Vegetarian Recipes")
       • Numeric range   (e.g. "Find Recipes Under 30 Minutes")
       • Enum/type filter (e.g. "Find Recipes by Cuisine")
       • A "List All" intent
       For each intent:
       • static var title: LocalizedStringResource
       • @Parameter(title:) for each user-facing parameter
       • perform() async throws -> some IntentResult
       • @MainActor for all SwiftData operations

    6. APP SHORTCUTS PROVIDER
       Register the top 3–5 intents as App Shortcuts with natural-language
       phrases using the ${applicationName} placeholder.

    CODING RULES
    ────────────
    • Swift 6 concurrency — use async/await, @MainActor, structured concurrency.
    • No DispatchQueue or semaphores.
    • Error handling: use AppIntentError with a descriptive message for \
    user-facing errors; let SwiftData errors propagate with throws.
    • Phrase intent titles as natural English: "Find Vegetarian Recipes" \
    not "FilterByVegetarianStatus".
    • All user-facing strings must be LocalizedStringResource literals.
    • Do NOT leave placeholder comments like "// TODO" or \
    "// Add your implementation here".
    • Model properties of type UUID, URL, Data are not suitable filter \
    parameters — skip them.
    • The code must work without any other external dependencies.
    """

    // MARK: - User Prompt

    /// Builds the per-model user prompt from a ``ParsedModel``.
    public func buildUserPrompt(for model: ParsedModel) -> String {
        var lines: [String] = []

        lines.append("Generate complete App Intents Swift code for the following SwiftData @Model:\n")
        lines.append("Model Class:   \(model.className)")

        if let displayName = model.displayName {
            lines.append("Display Name:  \(displayName)")
        }
        if let description = model.description {
            lines.append("Description:   \(description)")
        }
        if !model.keywords.isEmpty {
            lines.append("Keywords:      \(model.keywords.joined(separator: ", "))")
        }

        lines.append("\nStored Properties:")
        for prop in model.properties {
            let optional = prop.isOptional ? " (optional)" : ""
            lines.append("  • \(prop.name): \(prop.type)\(optional)")
        }

        let searchable = model.searchableProperties
        if !searchable.isEmpty {
            lines.append("\nPriority searchable properties (concentrate intents here):")
            for prop in searchable {
                lines.append("  • \(prop.name): \(prop.baseType)")
            }
            lines.append("\nSuggested intent ideas (generate these and add more):")
            for prop in searchable {
                lines.append(contentsOf: suggestedIntents(for: prop, modelName: model.displayName ?? model.className))
            }
        }

        lines.append("\nGenerate the complete Swift file now.")
        return lines.joined(separator: "\n")
    }

    // MARK: - Helpers

    private func suggestedIntents(for property: ParsedProperty, modelName: String) -> [String] {
        let label = property.name.camelToWords
        switch property.baseType {
        case "String":
            return ["  – Find \(modelName) by \(label)"]
        case "Bool":
            return [
                "  – Show \(label) \(modelName)s",
                "  – Show non-\(label) \(modelName)s"
            ]
        case "Int", "Double", "Float", "Int32", "Int64":
            return ["  – Find \(modelName)s with low/high \(label)"]
        default:
            return ["  – Find \(modelName) by \(label)"]
        }
    }
}

// MARK: - String Helper

extension String {
    /// Converts `"camelCaseWord"` → `"Camel Case Word"`.
    var camelToWords: String {
        let result = unicodeScalars.reduce(into: "") { (acc, scalar) in
            if CharacterSet.uppercaseLetters.contains(scalar) && !acc.isEmpty {
                acc += " "
            }
            acc += String(scalar)
        }
        return result.prefix(1).uppercased() + result.dropFirst()
    }
}
