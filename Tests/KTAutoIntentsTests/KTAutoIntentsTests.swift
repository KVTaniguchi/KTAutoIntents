import XCTest
@testable import KTAutoIntents

final class KTAutoIntentsTests: XCTestCase {

    // MARK: - AutoIntentable Defaults

    func testDefaultKeywordsAreEmpty() {
        struct MockModel: AutoIntentable {
            static var intentDisplayName: String { "Mock" }
            static var intentDescription: String { "A mock model" }
        }
        XCTAssertTrue(MockModel.intentKeywords.isEmpty)
    }

    func testDefaultSearchablePropertyNamesAreEmpty() {
        struct MockModel: AutoIntentable {
            static var intentDisplayName: String { "Mock" }
            static var intentDescription: String { "A mock model" }
        }
        XCTAssertTrue(MockModel.intentSearchablePropertyNames.isEmpty)
    }

    func testCustomKeywordsAreReturned() {
        struct MockModel: AutoIntentable {
            static var intentDisplayName: String { "Recipe" }
            static var intentDescription: String { "A cooking recipe" }
            static var intentKeywords: [String] { ["food", "cooking"] }
        }
        XCTAssertEqual(MockModel.intentKeywords, ["food", "cooking"])
    }

    // MARK: - IntentConfiguration

    func testNotConfiguredByDefault() {
        let config = IntentConfiguration()
        XCTAssertThrowsError(try config.makeContainer()) { error in
            XCTAssertTrue(error is IntentConfigurationError)
        }
    }

    func testReturnsFactoryResultAfterRegistration() throws {
        let config = IntentConfiguration()
        let sentinel = NSObject()
        config.register { sentinel }
        let result = try config.makeContainer()
        XCTAssertTrue(result === sentinel)
    }

    func testCachesContainer() throws {
        let config = IntentConfiguration()
        var callCount = 0
        config.register {
            callCount += 1
            return NSObject()
        }
        _ = try config.makeContainer()
        _ = try config.makeContainer()
        XCTAssertEqual(callCount, 1)
    }

    func testReCreatesAfterReRegistration() throws {
        let config = IntentConfiguration()
        config.register { NSObject() }
        let first = try config.makeContainer()

        config.register { NSObject() }
        let second = try config.makeContainer()
        XCTAssertFalse(first === second)
    }
}
