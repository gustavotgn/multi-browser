import Foundation

public struct BrowserRule: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var pattern: String
    public var sourceAppPattern: String
    public var browserBundleIdentifier: String
    public var browserName: String
    public var browserProfile: String
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        pattern: String,
        sourceAppPattern: String = "",
        browserBundleIdentifier: String,
        browserName: String,
        browserProfile: String = "",
        isEnabled: Bool = true
    ) {
        self.id = id
        self.pattern = pattern
        self.sourceAppPattern = sourceAppPattern
        self.browserBundleIdentifier = browserBundleIdentifier
        self.browserName = browserName
        self.browserProfile = browserProfile
        self.isEnabled = isEnabled
    }

    enum CodingKeys: String, CodingKey {
        case id
        case pattern
        case sourceAppPattern
        case browserBundleIdentifier
        case browserName
        case browserProfile
        case isEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        pattern = try container.decode(String.self, forKey: .pattern)
        sourceAppPattern = try container.decodeIfPresent(String.self, forKey: .sourceAppPattern) ?? ""
        browserBundleIdentifier = try container.decode(String.self, forKey: .browserBundleIdentifier)
        browserName = try container.decode(String.self, forKey: .browserName)
        browserProfile = try container.decodeIfPresent(String.self, forKey: .browserProfile) ?? ""
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
    }
}
