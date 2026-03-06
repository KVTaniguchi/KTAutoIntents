import Foundation

/// A thread-safe singleton that generated App Intents use to obtain a
/// `ModelContainer` at runtime.
///
/// Configure this **once** in your App's entry point — in the `App`
/// initialiser or `applicationDidFinishLaunching` — before any App Intent
/// is triggered by the system.
///
/// ## Setup
///
/// ```swift
/// import SwiftUI
/// import SwiftData
/// import KTAutoIntents
///
/// @main
/// struct RecipeApp: App {
///     init() {
///         IntentConfiguration.shared.register {
///             try ModelContainer(for: Recipe.self)
///         }
///     }
///
///     var body: some Scene {
///         WindowGroup { ContentView() }
///     }
/// }
/// ```
///
/// Generated intent files call `IntentConfiguration.shared.makeContainer()`
/// internally, so you never need to touch them directly.
public final class IntentConfiguration: @unchecked Sendable {

    // MARK: Singleton

    /// The shared configuration instance.
    public static let shared = IntentConfiguration()

    // MARK: Private State

    private let lock = NSLock()
    private var _factory: (() throws -> AnyObject)?

    private init() {}

    // MARK: Public API

    /// Register the factory that produces your app's `ModelContainer`.
    ///
    /// The closure is evaluated lazily on the first call to ``makeContainer()``
    /// and the result is **cached** — subsequent calls return the same instance.
    ///
    /// The parameter type is `AnyObject` to keep this runtime library free of
    /// a SwiftData import. Generated code casts the result to `ModelContainer`.
    ///
    /// - Parameter factory: A throwing closure that creates and returns a
    ///   `ModelContainer`. Called at most once.
    public func register(factory: @escaping () throws -> AnyObject) {
        lock.withLock { _factory = factory }
        // Reset cached container when a new factory is registered (e.g., in tests)
        lock.withLock { _container = nil }
    }

    // MARK: Container Access

    private var _container: AnyObject?

    /// Returns the cached `ModelContainer`, creating it via the registered
    /// factory on the first call.
    ///
    /// - Throws: ``IntentConfigurationError/notConfigured`` if ``register(factory:)``
    ///   has not been called, or rethrows any error from the factory itself.
    /// - Returns: The app's `ModelContainer` cast to `AnyObject`. Generated
    ///   code casts this back to `ModelContainer`.
    public func makeContainer() throws -> AnyObject {
        // Fast path: already created
        if let container = lock.withLock({ _container }) {
            return container
        }

        let factory = lock.withLock { _factory }
        guard let factory else {
            throw IntentConfigurationError.notConfigured
        }

        let container = try factory()
        lock.withLock { _container = container }
        return container
    }
}

// MARK: - Errors

/// Errors thrown by ``IntentConfiguration``.
public enum IntentConfigurationError: LocalizedError {

    /// Thrown when an App Intent is triggered before
    /// ``IntentConfiguration/register(factory:)`` has been called.
    case notConfigured

    public var errorDescription: String? {
        switch self {
        case .notConfigured:
            return """
            KTAutoIntents: IntentConfiguration.shared.register { … } must be \
            called before App Intents can access the model container. \
            Call this from your app's @main entry point.
            """
        }
    }
}
