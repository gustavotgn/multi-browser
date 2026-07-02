import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var rules: [BrowserRule]
    public var fallbackBrowserBundleIdentifier: String

    public init(
        rules: [BrowserRule] = [],
        fallbackBrowserBundleIdentifier: String = "com.apple.Safari"
    ) {
        self.rules = rules
        self.fallbackBrowserBundleIdentifier = fallbackBrowserBundleIdentifier
    }
}
