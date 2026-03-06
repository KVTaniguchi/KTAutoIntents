import Foundation

// MARK: - ParsedModel

/// A SwiftData `@Model` class extracted from Swift source code.
public struct ParsedModel: Sendable {

    /// The Swift class name (e.g. `"Recipe"`).
    public let className: String

    /// Extracted from `intentDisplayName` if the type conforms to `AutoIntentable`.
    public let displayName: String?

    /// Extracted from `intentDescription`.
    public let description: String?

    /// Extracted from `intentKeywords`.
    public let keywords: [String]

    /// Extracted from `intentSearchablePropertyNames`.
    public let searchablePropertyNames: [String]

    /// All stored properties found in the class body.
    public let properties: [ParsedProperty]

    /// Absolute path of the source file this model was parsed from.
    public let sourceFilePath: String

    public init(
        className: String,
        displayName: String? = nil,
        description: String? = nil,
        keywords: [String] = [],
        searchablePropertyNames: [String] = [],
        properties: [ParsedProperty] = [],
        sourceFilePath: String = ""
    ) {
        self.className = className
        self.displayName = displayName
        self.description = description
        self.keywords = keywords
        self.searchablePropertyNames = searchablePropertyNames
        self.properties = properties
        self.sourceFilePath = sourceFilePath
    }

    // MARK: Derived

    /// Properties that are candidates for search / filter intents.
    ///
    /// If `intentSearchablePropertyNames` was provided, only those properties
    /// are returned. Otherwise, an heuristic is applied: `String`, `Bool`,
    /// numeric types, and non-system types (not UUID/URL/Data) are included.
    public var searchableProperties: [ParsedProperty] {
        if !searchablePropertyNames.isEmpty {
            return properties.filter { searchablePropertyNames.contains($0.name) }
        }
        let systemTypes: Set<String> = ["UUID", "URL", "Data", "Date", "Any", "AnyObject"]
        return properties.filter { prop in
            let base = prop.baseType
            let primitives: Set<String> = ["String", "Bool", "Int", "Double", "Float",
                                           "Int32", "Int64", "UInt", "UInt32", "UInt64"]
            return primitives.contains(base) ||
                   (!systemTypes.contains(base) && !base.hasPrefix("[") && base != base.uppercased())
        }
    }
}

// MARK: - ParsedProperty

/// A single stored property of a parsed SwiftData model.
public struct ParsedProperty: Sendable {

    /// The property name (e.g. `"cuisineType"`).
    public let name: String

    /// The Swift type string (e.g. `"String"`, `"Int"`, `"Bool"`, `"CuisineType?"`).
    public let type: String

    /// Whether the type is declared optional (ends with `?`).
    public var isOptional: Bool { type.hasSuffix("?") }

    /// The non-optional base type.
    public var baseType: String { isOptional ? String(type.dropLast()) : type }

    public init(name: String, type: String) {
        self.name = name
        self.type = type
    }
}
