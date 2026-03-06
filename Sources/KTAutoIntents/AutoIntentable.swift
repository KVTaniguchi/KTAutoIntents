/// Adopt this protocol on your `@Model` class to mark it for App Intent
/// generation and to provide the LLM generator with metadata about the entity.
///
/// After conforming, run the CLI generator once. It reads your static metadata,
/// sends it to the LLM, and writes a `<ModelName>Intents.swift` file into your
/// project. Commit that file — there are **no runtime LLM calls**.
///
/// ## Quick Start
///
/// ```swift
/// import SwiftData
/// import KTAutoIntents
///
/// @Model
/// final class Recipe: AutoIntentable {
///     var name: String
///     var cuisineType: String
///     var preparationTime: Int   // minutes
///     var isVegetarian: Bool
///     var author: String?
///
///     // MARK: AutoIntentable
///     static var intentDisplayName: String { "Recipe" }
///     static var intentDescription: String {
///         "A cooking recipe with ingredients and estimated cooking time"
///     }
///     static var intentKeywords: [String] { ["food", "cooking", "meal", "dish"] }
///     static var intentSearchablePropertyNames: [String] {
///         ["name", "cuisineType", "isVegetarian"]
///     }
/// }
/// ```
///
/// Then run the generator:
///
/// ```bash
/// export GEMINI_API_KEY=your_key_here
/// KTAutoIntentsCLI generate \
///     --path ./MyApp/Models \
///     --output ./MyApp/GeneratedIntents
/// ```
///
/// Finally, add the generated file to your Xcode target and call:
///
/// ```swift
/// // In your @main App initialiser:
/// IntentConfiguration.shared.register {
///     try ModelContainer(for: Recipe.self)
/// }
/// ```
public protocol AutoIntentable {

    // MARK: Required

    /// A singular, human-readable name for this entity type.
    ///
    /// Used in intent titles and Siri responses.
    /// - Example: `"Recipe"`, `"Task"`, `"Contact"`
    static var intentDisplayName: String { get }

    /// A brief, user-facing description of this entity.
    ///
    /// Helps the LLM understand the entity's purpose and generate
    /// semantically relevant intent titles and phrases.
    /// - Example: `"A cooking recipe with ingredients and estimated time"`
    static var intentDescription: String { get }

    // MARK: Optional (have defaults)

    /// Keywords that help Siri understand natural-language queries
    /// related to this entity type.
    ///
    /// - Example: `["food", "cooking", "meal", "dish"]`
    static var intentKeywords: [String] { get }

    /// Names of stored properties that should be prioritised as search /
    /// filter criteria when generating intents.
    ///
    /// If empty, the generator infers searchable properties from property
    /// types (e.g. `String`, `Bool`, numerics).
    ///
    /// - Example: `["name", "cuisineType", "isVegetarian"]`
    static var intentSearchablePropertyNames: [String] { get }
}

// MARK: - Default Implementations

public extension AutoIntentable {
    static var intentKeywords: [String] { [] }
    static var intentSearchablePropertyNames: [String] { [] }
}
