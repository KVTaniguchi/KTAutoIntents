import XCTest
@testable import KTAutoIntentsGenerator

// XCTest is provided by Xcode.app — run these tests via:
//   xcodebuild test -scheme KTAutoIntentsGeneratorTests -destination 'platform=macOS'
// or open the package in Xcode and run the test target.

final class SwiftModelParserTests: XCTestCase {

    let parser = SwiftModelParser()

    func testDetectsSimpleModel() {
        let source = """
        @Model
        final class Recipe {
            var name: String = ""
            var preparationTime: Int = 0
        }
        """
        let models = parser.parseModels(in: source)
        XCTAssertEqual(models.count, 1)
        XCTAssertEqual(models[0].className, "Recipe")
    }

    func testDetectsMultipleModels() {
        let source = """
        @Model final class Foo { var x: Int = 0 }

        @Model
        class Bar { var y: String = "" }
        """
        let models = parser.parseModels(in: source)
        XCTAssertEqual(models.count, 2)
        XCTAssertEqual(models.map(\.className).sorted(), ["Bar", "Foo"])
    }

    func testIgnoresNonModelClasses() {
        let source = "class PlainClass { var name: String = \"\" }"
        XCTAssertTrue(parser.parseModels(in: source).isEmpty)
    }

    func testExtractsProperties() {
        let source = """
        @Model
        final class Task {
            var title: String = ""
            var isCompleted: Bool = false
            var priority: Int = 0
            var notes: String? = nil
        }
        """
        let props = parser.parseModels(in: source)[0].properties
        XCTAssertEqual(props.count, 4)
        XCTAssertEqual(props[0].name, "title")
        XCTAssertEqual(props[0].type, "String")
        XCTAssertEqual(props[3].name, "notes")
        XCTAssertTrue(props[3].isOptional)
    }

    func testSkipsComputedProperties() {
        let source = """
        @Model
        final class Item {
            var name: String = ""
            var displayName: String { name.uppercased() }
        }
        """
        let names = parser.parseModels(in: source)[0].properties.map(\.name)
        XCTAssertTrue(names.contains("name"))
        XCTAssertFalse(names.contains("displayName"))
    }

    func testExtractsAutoIntentableMetadata() {
        let source = """
        @Model
        final class Recipe: AutoIntentable {
            var name: String = ""
            static var intentDisplayName: String { "Recipe" }
            static var intentDescription: String { "A cooking recipe" }
            static var intentKeywords: [String] { ["food", "cooking"] }
            static var intentSearchablePropertyNames: [String] { ["name"] }
        }
        """
        let model = parser.parseModels(in: source)[0]
        XCTAssertEqual(model.displayName, "Recipe")
        XCTAssertEqual(model.description, "A cooking recipe")
        XCTAssertEqual(model.keywords, ["food", "cooking"])
        XCTAssertEqual(model.searchablePropertyNames, ["name"])
    }

    func testInferredSearchablePropertiesExcludesUUID() {
        let source = """
        @Model
        class Workout {
            var name: String = ""
            var duration: Int = 0
            var isFavorite: Bool = false
            var id: UUID = UUID()
        }
        """
        let names = parser.parseModels(in: source)[0].searchableProperties.map(\.name)
        XCTAssertTrue(names.contains("name"))
        XCTAssertTrue(names.contains("duration"))
        XCTAssertFalse(names.contains("id"))
    }

    func testParsesSampleFixtureFile() throws {
        let fixtureURL = Bundle.module.resourceURL!
            .appendingPathComponent("Fixtures")
            .appendingPathComponent("SampleModel.txt")
        let source = try String(contentsOf: fixtureURL, encoding: .utf8)
        let models = parser.parseModels(in: source, sourceFilePath: fixtureURL.path)
        XCTAssertFalse(models.isEmpty)
        XCTAssertEqual(models[0].className, "Book")
        XCTAssertEqual(models[0].displayName, "Book")
    }
}
