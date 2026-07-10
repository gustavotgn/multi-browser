import Foundation
import MultiBrowserHubCore

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAILED: \(message)\n", stderr)
        exit(1)
    }
}

func firstEnabledRuleWhosePatternIsContainedInURLWins() {
    let rules = [
        BrowserRule(pattern: "github.com", browserBundleIdentifier: "com.google.Chrome", browserName: "Google Chrome"),
        BrowserRule(pattern: "github.com/controlid", browserBundleIdentifier: "company.thebrowser.Browser", browserName: "Arc")
    ]

    let result = RoutingEngine.match(
        urlString: "https://github.com/controlid/project",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari"
    )

    expect(result.bundleIdentifier == "com.google.Chrome", "first matching rule wins")
    expect(result.reason == .matchedRule(rules[0].id), "result references first matching rule")
}

func disabledRulesAreIgnored() {
    let rules = [
        BrowserRule(pattern: "github.com", browserBundleIdentifier: "com.google.Chrome", browserName: "Google Chrome", isEnabled: false),
        BrowserRule(pattern: "github.com", browserBundleIdentifier: "company.thebrowser.Browser", browserName: "Arc")
    ]

    let result = RoutingEngine.match(
        urlString: "https://github.com/controlid/project",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari"
    )

    expect(result.bundleIdentifier == "company.thebrowser.Browser", "disabled rules are skipped")
    expect(result.reason == .matchedRule(rules[1].id), "enabled rule is reported")
}

func blankPatternsAreIgnoredAndFallbackIsUsed() {
    let rules = [
        BrowserRule(pattern: "   ", browserBundleIdentifier: "com.google.Chrome", browserName: "Google Chrome")
    ]

    let result = RoutingEngine.match(
        urlString: "https://example.com",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari"
    )

    expect(result.bundleIdentifier == "com.apple.Safari", "blank patterns fall back")
    expect(result.reason == .fallback, "fallback reason is reported")
}

func matchingIsCaseInsensitive() {
    let rules = [
        BrowserRule(pattern: "GITHUB.COM", browserBundleIdentifier: "com.google.Chrome", browserName: "Google Chrome")
    ]

    let result = RoutingEngine.match(
        urlString: "https://github.com/controlid/project",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari"
    )

    expect(result.bundleIdentifier == "com.google.Chrome", "matching is case-insensitive")
    expect(result.reason == .matchedRule(rules[0].id), "matched rule is reported")
}

func sourceAppPatternIsOptional() {
    let rules = [
        BrowserRule(pattern: "github.com", browserBundleIdentifier: "com.google.Chrome", browserName: "Google Chrome")
    ]

    let result = RoutingEngine.match(
        urlString: "https://github.com/controlid/project",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari",
        sourceApp: nil
    )

    expect(result.bundleIdentifier == "com.google.Chrome", "blank source app pattern does not block URL match")
}

func urlPatternIsOptionalWhenSourceAppPatternIsConfigured() {
    let rules = [
        BrowserRule(
            pattern: "",
            sourceAppPattern: "slack",
            browserBundleIdentifier: "com.google.Chrome",
            browserName: "Google Chrome"
        )
    ]

    let result = RoutingEngine.match(
        urlString: "https://example.com/anything",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari",
        sourceApp: SourceAppInfo(name: "Slack", bundleIdentifier: "com.tinyspeck.slackmacgap")
    )

    expect(result.bundleIdentifier == "com.google.Chrome", "source-only rules match any URL from that source")
    expect(result.reason == .matchedRule(rules[0].id), "source-only matched rule is reported")
}

func completelyBlankRulesAreIgnored() {
    let rules = [
        BrowserRule(
            pattern: "",
            sourceAppPattern: "",
            browserBundleIdentifier: "com.google.Chrome",
            browserName: "Google Chrome"
        )
    ]

    let result = RoutingEngine.match(
        urlString: "https://example.com/anything",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari",
        sourceApp: SourceAppInfo(name: "Slack", bundleIdentifier: "com.tinyspeck.slackmacgap")
    )

    expect(result.bundleIdentifier == "com.apple.Safari", "completely blank rules are ignored")
    expect(result.reason == .fallback, "blank rule falls back")
}

func sourceAppPatternMustMatchWhenConfigured() {
    let rules = [
        BrowserRule(
            pattern: "github.com",
            sourceAppPattern: "slack",
            browserBundleIdentifier: "com.google.Chrome",
            browserName: "Google Chrome"
        ),
        BrowserRule(
            pattern: "github.com",
            sourceAppPattern: "mail",
            browserBundleIdentifier: "company.thebrowser.Browser",
            browserName: "Arc"
        )
    ]

    let result = RoutingEngine.match(
        urlString: "https://github.com/controlid/project",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari",
        sourceApp: SourceAppInfo(name: "Slack", bundleIdentifier: "com.tinyspeck.slackmacgap")
    )

    expect(result.bundleIdentifier == "com.google.Chrome", "source app pattern narrows matching rule")
    expect(result.reason == .matchedRule(rules[0].id), "source app matched rule is reported")
}

func sourceAppMismatchFallsThroughToLaterRule() {
    let rules = [
        BrowserRule(
            pattern: "github.com",
            sourceAppPattern: "mail",
            browserBundleIdentifier: "company.thebrowser.Browser",
            browserName: "Arc"
        ),
        BrowserRule(
            pattern: "github.com",
            browserBundleIdentifier: "com.google.Chrome",
            browserName: "Google Chrome"
        )
    ]

    let result = RoutingEngine.match(
        urlString: "https://github.com/controlid/project",
        rules: rules,
        fallbackBundleIdentifier: "com.apple.Safari",
        sourceApp: SourceAppInfo(name: "Slack", bundleIdentifier: "com.tinyspeck.slackmacgap")
    )

    expect(result.bundleIdentifier == "com.google.Chrome", "source app mismatch falls through")
    expect(result.reason == .matchedRule(rules[1].id), "later URL-only rule wins after source mismatch")
}

func appLocationRecognizesApplicationsFolder() {
    expect(
        AppLocation.isInApplications(URL(fileURLWithPath: "/Applications/Multi Browser Hub.app")),
        "app inside /Applications is recognized"
    )
    expect(
        AppLocation.isInApplications(URL(fileURLWithPath: "/Users/example/Applications/Multi Browser Hub.app")),
        "app inside user Applications is recognized"
    )
}

func appLocationRecognizesExternalLaunchLocations() {
    expect(
        AppLocation.shouldOfferMoveToApplications(for: URL(fileURLWithPath: "/Volumes/Multi Browser Hub/Multi Browser Hub.app")),
        "app launched from mounted DMG should offer move"
    )
    expect(
        AppLocation.shouldOfferMoveToApplications(for: URL(fileURLWithPath: "/Users/example/Downloads/Multi Browser Hub.app")),
        "app launched from Downloads should offer move"
    )
    expect(
        !AppLocation.shouldOfferMoveToApplications(for: URL(fileURLWithPath: "/Applications/Multi Browser Hub.app")),
        "app launched from /Applications should not offer move"
    )
}

firstEnabledRuleWhosePatternIsContainedInURLWins()
disabledRulesAreIgnored()
blankPatternsAreIgnoredAndFallbackIsUsed()
matchingIsCaseInsensitive()
sourceAppPatternIsOptional()
urlPatternIsOptionalWhenSourceAppPatternIsConfigured()
completelyBlankRulesAreIgnored()
sourceAppPatternMustMatchWhenConfigured()
sourceAppMismatchFallsThroughToLaterRule()
appLocationRecognizesApplicationsFolder()
appLocationRecognizesExternalLaunchLocations()

print("All routing checks passed.")
