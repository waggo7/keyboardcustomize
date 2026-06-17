import Foundation

public enum ProfileStoreError: Error, Equatable {
    case unsupportedSchemaVersion(Int)
}

public enum ProfileStore {
    public static let currentSchemaVersion = 1

    public static func encode(_ profile: DeviceProfile) throws -> Data {
        var normalized = profile
        normalized.schemaVersion = currentSchemaVersion

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(normalized)
    }

    public static func decode(_ data: Data) throws -> DeviceProfile {
        let decoder = JSONDecoder()
        let profile = try decoder.decode(DeviceProfile.self, from: data)
        guard profile.schemaVersion == currentSchemaVersion else {
            throw ProfileStoreError.unsupportedSchemaVersion(profile.schemaVersion)
        }
        return profile
    }

    public static func save(_ profile: DeviceProfile, to url: URL) throws {
        let data = try encode(profile)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
    }

    public static func load(from url: URL) throws -> DeviceProfile {
        try decode(try Data(contentsOf: url))
    }
}
