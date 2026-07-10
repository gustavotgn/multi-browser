import Foundation
import MultiBrowserHubCore

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var rules: [BrowserRule] = []
    @Published var fallbackBrowserBundleIdentifier = "com.apple.Safari"
    @Published var browsers: [BrowserApp] = []
    @Published var browserProfilesByBundleIdentifier: [String: [BrowserProfile]] = [:]
    @Published var selectedRuleID: BrowserRule.ID?
    @Published var testURL = ""
    @Published var testSourceApp = ""
    @Published var testResult = "No URL tested yet."
    @Published var lastOpenedURL = ""
    @Published var lastSourceApp = ""
    @Published var statusMessage = ""
    @Published var isDefaultBrowser = false

    private let store: SettingsStore

    init(store: SettingsStore? = nil) {
        self.store = store ?? (try! SettingsStore())
        browsers = BrowserLocator.installedBrowsers()
        reloadBrowserProfiles()
        load()
        ensureUsableFallback()
        refreshDefaultBrowserStatus()
    }

    var selectedRule: BrowserRule? {
        get {
            guard let selectedRuleID else { return nil }
            return rules.first { $0.id == selectedRuleID }
        }
        set {
            guard let selectedRuleID, let newValue, let index = rules.firstIndex(where: { $0.id == selectedRuleID }) else {
                return
            }

            rules[index] = newValue
            save()
        }
    }

    var fallbackBrowserName: String {
        BrowserLocator.browser(bundleIdentifier: fallbackBrowserBundleIdentifier, in: browsers)?.name ?? fallbackBrowserBundleIdentifier
    }

    func addRule() {
        let browser = selectedBrowserOrFallback()
        let rule = BrowserRule(
            pattern: "",
            browserBundleIdentifier: browser.bundleIdentifier,
            browserName: browser.name
        )

        rules.append(rule)
        selectedRuleID = rule.id
        save()
    }

    func removeSelectedRule() {
        guard let selectedRuleID else { return }
        rules.removeAll { $0.id == selectedRuleID }
        self.selectedRuleID = rules.first?.id
        save()
    }

    func moveSelectedRuleUp() {
        moveSelectedRule(offset: -1)
    }

    func moveSelectedRuleDown() {
        moveSelectedRule(offset: 1)
    }

    func updateSelectedRule(
        pattern: String? = nil,
        sourceAppPattern: String? = nil,
        browserBundleIdentifier: String? = nil,
        browserProfile: String? = nil,
        isEnabled: Bool? = nil
    ) {
        guard let selectedRuleID, let index = rules.firstIndex(where: { $0.id == selectedRuleID }) else {
            return
        }

        if let pattern {
            rules[index].pattern = pattern
        }

        if let sourceAppPattern {
            rules[index].sourceAppPattern = sourceAppPattern
        }

        if let browserBundleIdentifier {
            rules[index].browserBundleIdentifier = browserBundleIdentifier
            rules[index].browserName = BrowserLocator.browser(bundleIdentifier: browserBundleIdentifier, in: browsers)?.name ?? browserBundleIdentifier
        }

        if let browserProfile {
            rules[index].browserProfile = browserProfile
        }

        if let isEnabled {
            rules[index].isEnabled = isEnabled
        }

        save()
    }

    func updateFallbackBrowser(_ bundleIdentifier: String) {
        fallbackBrowserBundleIdentifier = bundleIdentifier
        save()
    }

    func testCurrentURL() {
        let trimmedURL = testURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else {
            testResult = "Enter a URL to test."
            return
        }

        let result = RoutingEngine.match(
            urlString: trimmedURL,
            rules: rules,
            fallbackBundleIdentifier: fallbackBrowserBundleIdentifier,
            sourceApp: testSourceAppInfo()
        )

        let browserName = BrowserLocator.browser(bundleIdentifier: result.bundleIdentifier, in: browsers)?.name ?? result.bundleIdentifier
        switch result.reason {
        case .matchedRule(let ruleID):
            let index = rules.firstIndex { $0.id == ruleID }.map { $0 + 1 } ?? 0
            testResult = "Rule \(index) -> \(browserName)"
        case .fallback:
            testResult = "Fallback -> \(browserName)"
        }
    }

    func handleIncomingURL(_ url: URL, sourceApp: SourceAppInfo? = nil) {
        let result = RoutingEngine.match(
            urlString: url.absoluteString,
            rules: rules,
            fallbackBundleIdentifier: fallbackBrowserBundleIdentifier,
            sourceApp: sourceApp
        )

        URLDispatcher.open(
            url,
            withBundleIdentifier: result.bundleIdentifier,
            profile: browserProfile(for: result)
        )
        lastOpenedURL = url.absoluteString
        lastSourceApp = sourceApp?.searchableText ?? ""
        statusMessage = "Opened in \(BrowserLocator.browser(bundleIdentifier: result.bundleIdentifier, in: browsers)?.name ?? result.bundleIdentifier)"
    }

    func reloadBrowsers() {
        browsers = BrowserLocator.installedBrowsers()
        reloadBrowserProfiles()
        ensureUsableFallback()
    }

    func profiles(for bundleIdentifier: String) -> [BrowserProfile] {
        browserProfilesByBundleIdentifier[bundleIdentifier] ?? []
    }

    func refreshDefaultBrowserStatus() {
        isDefaultBrowser = DefaultBrowserManager.isDefaultBrowser()
    }

    func requestDefaultBrowser() {
        do {
            try DefaultBrowserManager.setAsDefaultBrowser()
            refreshDefaultBrowserStatus()
            statusMessage = isDefaultBrowser
                ? "Multi Browser Hub is the default browser."
                : "macOS did not confirm Multi Browser Hub as the default browser yet."
        } catch {
            refreshDefaultBrowserStatus()
            statusMessage = error.localizedDescription
        }
    }

    private func load() {
        do {
            let settings = try store.load()
            rules = settings.rules
            fallbackBrowserBundleIdentifier = settings.fallbackBrowserBundleIdentifier
            selectedRuleID = rules.first?.id
        } catch {
            statusMessage = "Could not load settings: \(error.localizedDescription)"
        }
    }

    private func save() {
        do {
            try store.save(AppSettings(rules: rules, fallbackBrowserBundleIdentifier: fallbackBrowserBundleIdentifier))
            statusMessage = "Saved."
        } catch {
            statusMessage = "Could not save settings: \(error.localizedDescription)"
        }
    }

    private func moveSelectedRule(offset: Int) {
        guard let selectedRuleID, let index = rules.firstIndex(where: { $0.id == selectedRuleID }) else {
            return
        }

        let destination = index + offset
        guard rules.indices.contains(destination) else {
            return
        }

        rules.swapAt(index, destination)
        save()
    }

    private func ensureUsableFallback() {
        guard !browsers.isEmpty else { return }

        if BrowserLocator.browser(bundleIdentifier: fallbackBrowserBundleIdentifier, in: browsers) == nil {
            fallbackBrowserBundleIdentifier = browsers[0].bundleIdentifier
            save()
        }
    }

    private func selectedBrowserOrFallback() -> BrowserApp {
        BrowserLocator.browser(bundleIdentifier: fallbackBrowserBundleIdentifier, in: browsers)
            ?? browsers.first
            ?? BrowserApp(name: "Safari", bundleIdentifier: "com.apple.Safari")
    }

    private func reloadBrowserProfiles() {
        browserProfilesByBundleIdentifier = browsers.reduce(into: [:]) { profilesByBrowser, browser in
            let profiles = BrowserProfileLocator.profiles(for: browser.bundleIdentifier)
            if !profiles.isEmpty {
                profilesByBrowser[browser.bundleIdentifier] = profiles
            }
        }
    }

    private func browserProfile(for result: RoutingResult) -> String? {
        guard case .matchedRule(let ruleID) = result.reason,
              let rule = rules.first(where: { $0.id == ruleID }) else {
            return nil
        }

        let trimmedProfile = rule.browserProfile.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedProfile.isEmpty ? nil : trimmedProfile
    }

    private func testSourceAppInfo() -> SourceAppInfo? {
        let trimmedSourceApp = testSourceApp.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSourceApp.isEmpty else {
            return nil
        }

        return SourceAppInfo(name: trimmedSourceApp, bundleIdentifier: trimmedSourceApp, path: trimmedSourceApp)
    }
}
