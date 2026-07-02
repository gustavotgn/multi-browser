import Foundation

public struct BrowserApp: Identifiable, Hashable, Codable, Sendable {
    public var id: String { bundleIdentifier }

    public var name: String
    public var bundleIdentifier: String
    public var path: String?

    public init(name: String, bundleIdentifier: String, path: String? = nil) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
    }
}
