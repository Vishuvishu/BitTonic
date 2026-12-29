import Foundation

public final class JSONPreferencesStore: PreferencesStoreProtocol {
    public let fileURL: URL
    private let fileManager: FileManager
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(fileURL: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        self.fileURL = fileURL ?? Self.defaultFileURL(fileManager: fileManager)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = encoder
        self.decoder = JSONDecoder()
    }

    public static func defaultFileURL(fileManager: FileManager = .default) -> URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        return appSupport
            .appendingPathComponent("BitTonic", isDirectory: true)
            .appendingPathComponent("preferences.json", isDirectory: false)
    }

    public func load() -> UserPreferences {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return .default
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try decoder.decode(UserPreferences.self, from: data)
            guard decoded.schemaVersion >= 1 else {
                return .default
            }
            return decoded.clamped()
        } catch {
            // Safe fallback on corrupt or unreadable JSON; never crash at launch.
            return .default
        }
    }

    public func save(_ preferences: UserPreferences) throws {
        let sanitized = preferences.clamped()
        let directory = fileURL.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        let data = try encoder.encode(sanitized)
        try data.write(to: fileURL, options: [.atomic])
    }

    public func resetToDefaults() throws -> UserPreferences {
        let defaults = UserPreferences.default
        try save(defaults)
        return defaults
    }
}
