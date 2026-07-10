import Foundation

public enum RoutingReason: Equatable, Sendable {
    case matchedRule(UUID)
    case fallback
}

public struct RoutingResult: Equatable, Sendable {
    public var bundleIdentifier: String
    public var reason: RoutingReason

    public init(bundleIdentifier: String, reason: RoutingReason) {
        self.bundleIdentifier = bundleIdentifier
        self.reason = reason
    }
}

public enum RoutingEngine {
    public static func match(
        urlString: String,
        rules: [BrowserRule],
        fallbackBundleIdentifier: String,
        sourceApp: SourceAppInfo? = nil
    ) -> RoutingResult {
        let normalizedURL = urlString.lowercased()
        let normalizedSourceApp = sourceApp?.searchableText.lowercased() ?? ""

        for rule in rules where rule.isEnabled {
            let normalizedPattern = rule.pattern.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let normalizedSourcePattern = rule.sourceAppPattern.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

            let hasURLPattern = !normalizedPattern.isEmpty
            let hasSourcePattern = !normalizedSourcePattern.isEmpty
            guard hasURLPattern || hasSourcePattern else {
                continue
            }

            let urlMatches = !hasURLPattern || normalizedURL.contains(normalizedPattern)
            let sourceMatches = normalizedSourcePattern.isEmpty || normalizedSourceApp.contains(normalizedSourcePattern)

            if urlMatches && sourceMatches {
                return RoutingResult(
                    bundleIdentifier: rule.browserBundleIdentifier,
                    reason: .matchedRule(rule.id)
                )
            }
        }

        return RoutingResult(bundleIdentifier: fallbackBundleIdentifier, reason: .fallback)
    }
}
