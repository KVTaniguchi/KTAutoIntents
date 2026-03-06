import Foundation

// MARK: - FileWriterError

public enum FileWriterError: LocalizedError {
    case couldNotCreateDirectory(String)
    case couldNotWriteFile(String, any Error)

    public var errorDescription: String? {
        switch self {
        case .couldNotCreateDirectory(let path):
            return "Could not create output directory: \(path)"
        case .couldNotWriteFile(let path, let error):
            return "Could not write \(path): \(error.localizedDescription)"
        }
    }
}

// MARK: - FileWriter

/// Writes generated Swift source files to an output directory.
public struct FileWriter: Sendable {

    public init() {}

    /// Write the generated source for a model to the output directory.
    ///
    /// The filename is derived from the model class name:
    /// `Recipe` → `RecipeIntents.swift`
    ///
    /// - Parameters:
    ///   - source: The Swift source string to write.
    ///   - modelName: The model class name (used to derive the filename).
    ///   - outputDirectoryURL: Destination directory. Created if it doesn't exist.
    /// - Returns: The URL of the written file.
    @discardableResult
    public func write(
        source: String,
        for modelName: String,
        to outputDirectoryURL: URL
    ) throws -> URL {
        let fm = FileManager.default

        // Create output directory if needed
        if !fm.fileExists(atPath: outputDirectoryURL.path) {
            do {
                try fm.createDirectory(at: outputDirectoryURL, withIntermediateDirectories: true)
            } catch {
                throw FileWriterError.couldNotCreateDirectory(outputDirectoryURL.path)
            }
        }

        let fileName = "\(modelName)Intents.swift"
        let outputURL = outputDirectoryURL.appendingPathComponent(fileName)

        do {
            try source.write(to: outputURL, atomically: true, encoding: .utf8)
        } catch {
            throw FileWriterError.couldNotWriteFile(outputURL.path, error)
        }

        return outputURL
    }
}
