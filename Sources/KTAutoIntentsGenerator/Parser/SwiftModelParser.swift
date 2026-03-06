import Foundation

// MARK: - SwiftModelParserError

public enum SwiftModelParserError: LocalizedError {
    case directoryNotFound(String)
    case fileReadFailure(String, any Error)

    public var errorDescription: String? {
        switch self {
        case .directoryNotFound(let path):
            return "Directory not found: \(path)"
        case .fileReadFailure(let path, let error):
            return "Could not read \(path): \(error.localizedDescription)"
        }
    }
}

// MARK: - SwiftModelParser

/// Scans Swift source files for `@Model` classes and extracts structured
/// metadata used by the LLM prompt builder and code generator.
///
/// The parser uses `NSRegularExpression` for robust cross-platform pattern
/// matching. It does **not** perform full AST parsing, but covers the vast
/// majority of real-world SwiftData model declarations.
public struct SwiftModelParser: Sendable {

    public init() {}

    // MARK: - Public API

    /// Recursively scan a directory and return all `@Model` classes found.
    public func parseModels(in directoryURL: URL) throws -> [ParsedModel] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: directoryURL.path) else {
            throw SwiftModelParserError.directoryNotFound(directoryURL.path)
        }

        guard let enumerator = fm.enumerator(
            at: directoryURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            throw SwiftModelParserError.directoryNotFound(directoryURL.path)
        }

        var models: [ParsedModel] = []
        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension == "swift" else { continue }
            do {
                let source = try String(contentsOf: fileURL, encoding: .utf8)
                let fileModels = parseModels(in: source, sourceFilePath: fileURL.path)
                models.append(contentsOf: fileModels)
            } catch {
                throw SwiftModelParserError.fileReadFailure(fileURL.path, error)
            }
        }
        return models
    }

    /// Parse raw Swift source text and return all `@Model` classes found.
    ///
    /// Public so unit tests can call it directly with fixture strings.
    public func parseModels(in source: String, sourceFilePath: String = "") -> [ParsedModel] {
        var models: [ParsedModel] = []
        var searchStart = source.startIndex

        while searchStart < source.endIndex {
            guard let modelRange = source.range(
                of: "@Model",
                options: .literal,
                range: searchStart..<source.endIndex
            ) else { break }
            searchStart = modelRange.upperBound

            guard let (className, body) = extractClassNameAndBody(
                after: modelRange.upperBound, in: source
            ) else { continue }

            let properties = extractStoredProperties(from: body)
            let displayName = extractStaticStringVar(named: "intentDisplayName", from: body)
            let desc = extractStaticStringVar(named: "intentDescription", from: body)
            let keywords = extractStaticStringArray(named: "intentKeywords", from: body)
            let searchableNames = extractStaticStringArray(named: "intentSearchablePropertyNames", from: body)

            models.append(ParsedModel(
                className: className,
                displayName: displayName,
                description: desc,
                keywords: keywords,
                searchablePropertyNames: searchableNames,
                properties: properties,
                sourceFilePath: sourceFilePath
            ))
        }
        return models
    }

    // MARK: - Private: Class Extraction

    private func extractClassNameAndBody(
        after start: String.Index, in source: String
    ) -> (name: String, body: String)? {
        let slice = String(source[start...])

        // Matches: [access] [final] class ClassName
        // Uses NSRegularExpression to avoid Swift regex literal issues
        guard let classRegex = try? NSRegularExpression(
            pattern: "(?:(?:public|internal|private|fileprivate|open|final|@\\w+)\\s+)*class\\s+(\\w+)"
        ) else { return nil }

        let nsSlice = slice as NSString
        let nsRange = NSRange(location: 0, length: nsSlice.length)
        guard let match = classRegex.firstMatch(in: slice, range: nsRange),
              let nameRange = Range(match.range(at: 1), in: slice) else { return nil }

        let className = String(slice[nameRange])

        // Simpler: find '{' in source from (start + match.range.upperBound)
        guard let matchFullRange = Range(match.range, in: slice) else { return nil }
        let matchEndInSlice = matchFullRange.upperBound
        let absoluteMatchEnd = source.index(start, offsetBy: slice.distance(from: slice.startIndex, to: matchEndInSlice))
        let afterMatchInSource = source[absoluteMatchEnd...]
        guard let absoluteBraceIdx = afterMatchInSource.firstIndex(of: "{") else { return nil }

        guard let bodyRange = bracketedRange(in: source, openingAt: absoluteBraceIdx) else {
            return nil
        }

        let body = String(source[bodyRange])
        return (className, body)
    }

    private func bracketedRange(in source: String, openingAt openBrace: String.Index) -> Range<String.Index>? {
        guard source[openBrace] == "{" else { return nil }
        var depth = 1
        var idx = source.index(after: openBrace)
        let innerStart = idx

        while idx < source.endIndex && depth > 0 {
            switch source[idx] {
            case "{": depth += 1
            case "}": depth -= 1
            default: break
            }
            if depth > 0 { idx = source.index(after: idx) }
        }
        guard depth == 0 else { return nil }
        return innerStart..<idx
    }

    // MARK: - Private: Property Extraction

    private func extractStoredProperties(from body: String) -> [ParsedProperty] {
        // Matches stored `var name: Type` — stops at newline, '=' , or '{' (computed)
        // Skips 'static var' by requiring no 'static' keyword before 'var'
        guard let regex = try? NSRegularExpression(
            pattern: "(?m)^[ \\t]*(?:(?:public|internal|private|fileprivate|open)[ \\t]+)?var[ \\t]+(\\w+)[ \\t]*:[ \\t]*([^\\n={]+)",
            options: []
        ) else { return [] }

        let ns = body as NSString
        let range = NSRange(location: 0, length: ns.length)
        let matches = regex.matches(in: body, range: range)

        let metadataNames: Set<String> = [
            "intentDisplayName", "intentDescription",
            "intentKeywords", "intentSearchablePropertyNames"
        ]

        return matches.compactMap { m -> ParsedProperty? in
            guard let nameRange = Range(m.range(at: 1), in: body),
                  let typeRange = Range(m.range(at: 2), in: body) else { return nil }
            let name = String(body[nameRange]).trimmingCharacters(in: .whitespaces)
            let type = String(body[typeRange]).trimmingCharacters(in: .whitespaces)
            guard !metadataNames.contains(name) else { return nil }
            return ParsedProperty(name: name, type: type)
        }
    }

    // MARK: - Private: Static Metadata Extraction

    private func extractStaticStringVar(named varName: String, from body: String) -> String? {
        // Matches: static var intentDisplayName: String { "VALUE" }
        let escaped = NSRegularExpression.escapedPattern(for: varName)
        guard let regex = try? NSRegularExpression(
            pattern: "static\\s+var\\s+" + escaped + "\\s*:\\s*String\\s*\\{\\s*(?:return\\s+)?\"([^\"]+)\"\\s*\\}"
        ) else { return nil }

        let ns = body as NSString
        let range = NSRange(location: 0, length: ns.length)
        guard let match = regex.firstMatch(in: body, range: range),
              let valueRange = Range(match.range(at: 1), in: body) else { return nil }
        return String(body[valueRange])
    }

    private func extractStaticStringArray(named varName: String, from body: String) -> [String] {
        // Matches: static var intentKeywords: [String] { ["a", "b"] }
        let escaped = NSRegularExpression.escapedPattern(for: varName)
        guard let outerRegex = try? NSRegularExpression(
            pattern: "static\\s+var\\s+" + escaped + "\\s*:\\s*\\[String\\]\\s*\\{\\s*\\[([^\\]]+)\\]\\s*\\}"
        ) else { return [] }

        let ns = body as NSString
        let outerRange = NSRange(location: 0, length: ns.length)
        guard let outerMatch = outerRegex.firstMatch(in: body, range: outerRange),
              let arrayContentRange = Range(outerMatch.range(at: 1), in: body) else { return [] }

        let arrayContent = String(body[arrayContentRange])

        // Extract individual quoted strings
        guard let innerRegex = try? NSRegularExpression(pattern: "\"([^\"]+)\"") else { return [] }
        let nsContent = arrayContent as NSString
        let innerRange = NSRange(location: 0, length: nsContent.length)
        let innerMatches = innerRegex.matches(in: arrayContent, range: innerRange)

        return innerMatches.compactMap { m -> String? in
            guard let r = Range(m.range(at: 1), in: arrayContent) else { return nil }
            return String(arrayContent[r])
        }
    }
}
