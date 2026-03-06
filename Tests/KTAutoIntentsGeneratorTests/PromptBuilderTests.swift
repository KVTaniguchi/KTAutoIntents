import XCTest
@testable import KTAutoIntentsGenerator

final class PromptBuilderTests: XCTestCase {

    let builder = PromptBuilder()

    // MARK: - System Prompt

    func testSystemPromptContainsKeyInstructions() {
        let prompt = PromptBuilder.systemPrompt
        XCTAssertTrue(prompt.contains("AppEntity"))
        XCTAssertTrue(prompt.contains("EntityQuery"))
        XCTAssertTrue(prompt.contains("AppIntent"))
        XCTAssertTrue(prompt.contains("AppShortcutsProvider"))
        XCTAssertTrue(prompt.contains("@MainActor"))
        XCTAssertTrue(prompt.contains("Swift 6"))
    }

    func testSystemPromptForbidsMarkdown() {
        XCTAssertTrue(PromptBuilder.systemPrompt.contains("No markdown code fences"))
    }

    // MARK: - User Prompt

    func testUserPromptIncludesClassName() {
        let model = ParsedModel(className: "Task")
        let prompt = builder.buildUserPrompt(for: model)
        XCTAssertTrue(prompt.contains("Task"))
    }

    func testUserPromptIncludesDisplayNameWhenAvailable() {
        let model = ParsedModel(className: "Recipe", displayName: "Recipe")
        let prompt = builder.buildUserPrompt(for: model)
        XCTAssertTrue(prompt.contains("Display Name"))
        XCTAssertTrue(prompt.contains("Recipe"))
    }

    func testUserPromptIncludesAllProperties() {
        let model = ParsedModel(
            className: "Recipe",
            properties: [
                ParsedProperty(name: "name", type: "String"),
                ParsedProperty(name: "isVegetarian", type: "Bool"),
                ParsedProperty(name: "cookingTime", type: "Int"),
            ]
        )
        let prompt = builder.buildUserPrompt(for: model)
        XCTAssertTrue(prompt.contains("name"))
        XCTAssertTrue(prompt.contains("isVegetarian"))
        XCTAssertTrue(prompt.contains("cookingTime"))
    }

    func testUserPromptGeneratesIntentSuggestions() {
        let model = ParsedModel(
            className: "Recipe",
            properties: [
                ParsedProperty(name: "name", type: "String"),
                ParsedProperty(name: "isVegetarian", type: "Bool"),
            ]
        )
        let prompt = builder.buildUserPrompt(for: model)
        XCTAssertTrue(prompt.contains("intent ideas"))
    }

    // MARK: - String Extension

    func testCamelToWords() {
        XCTAssertEqual("cuisineType".camelToWords, "Cuisine Type")
        XCTAssertEqual("isVegetarian".camelToWords, "Is Vegetarian")
        XCTAssertEqual("preparationTime".camelToWords, "Preparation Time")
        XCTAssertEqual("name".camelToWords, "Name")
    }
}
