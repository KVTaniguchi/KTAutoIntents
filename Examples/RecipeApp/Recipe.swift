import SwiftData
import KTAutoIntents

/// A sample Recipe model demonstrating how to conform to `AutoIntentable`.
///
/// After running the CLI generator, a `RecipeIntents.swift` file will be
/// created in your output directory containing ready-to-use App Intents for:
///
/// - Searching recipes by name
/// - Filtering by cuisine type
/// - Finding recipes under a preparation time threshold
/// - Showing only vegetarian recipes
/// - And more…
///
/// # Usage
///
/// 1. Add this package to your project via SPM.
/// 2. Conform your model to `AutoIntentable` (as shown below).
/// 3. Run the generator:
///    ```bash
///    export GEMINI_API_KEY=your_key_here
///    swift run KTAutoIntentsCLI generate \
///        --path ./Examples/RecipeApp \
///        --output ./Examples/RecipeApp/GeneratedIntents
///    ```
/// 4. Add generated files to your Xcode target.
/// 5. In your `App` initialiser:
///    ```swift
///    IntentConfiguration.shared.register {
///        try ModelContainer(for: Recipe.self)
///    }
///    ```
@Model
final class Recipe: AutoIntentable {

    // MARK: Stored Properties

    var name: String
    var cuisineType: String
    var preparationTime: Int   // minutes
    var isVegetarian: Bool
    var servings: Int
    var difficultyLevel: String  // "Easy", "Medium", "Hard"
    var author: String?
    var rating: Double?

    // MARK: Init

    init(
        name: String,
        cuisineType: String,
        preparationTime: Int,
        isVegetarian: Bool = false,
        servings: Int = 2,
        difficultyLevel: String = "Medium",
        author: String? = nil,
        rating: Double? = nil
    ) {
        self.name = name
        self.cuisineType = cuisineType
        self.preparationTime = preparationTime
        self.isVegetarian = isVegetarian
        self.servings = servings
        self.difficultyLevel = difficultyLevel
        self.author = author
        self.rating = rating
    }

    // MARK: AutoIntentable

    static var intentDisplayName: String { "Recipe" }

    static var intentDescription: String {
        "A cooking recipe with ingredients, cuisine type, and preparation time"
    }

    static var intentKeywords: [String] {
        ["food", "cooking", "meal", "recipe", "dish", "chef", "kitchen"]
    }

    static var intentSearchablePropertyNames: [String] {
        ["name", "cuisineType", "isVegetarian", "preparationTime", "difficultyLevel"]
    }
}
