import Foundation

public struct SourceAppInfo: Equatable, Sendable {
    public var name: String?
    public var bundleIdentifier: String?
    public var path: String?

    public init(name: String? = nil, bundleIdentifier: String? = nil, path: String? = nil) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
    }

    public var searchableText: String {
        [name, bundleIdentifier, path]
            .compactMap { $0 }
            .joined(separator: " ")
    }
}
