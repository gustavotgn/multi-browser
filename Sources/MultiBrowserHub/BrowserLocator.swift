import AppKit
import CoreServices
import Foundation
import MultiBrowserHubCore

enum BrowserLocator {
    static func installedBrowsers() -> [BrowserApp] {
        let urlCapableBrowsers: [BrowserApp] = urlsForHTTPApplications().compactMap { url in
            browserApp(url)
        }
        let knownInstalledBrowsers: [BrowserApp] = knownBrowsers.compactMap { browser in
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: browser.bundleIdentifier) else {
                return nil
            }

            return BrowserApp(name: browser.name, bundleIdentifier: browser.bundleIdentifier, path: url.path)
        }

        return (urlCapableBrowsers + knownInstalledBrowsers)
            .reduce(into: [String: BrowserApp]()) { browsers, browser in
                browsers[browser.bundleIdentifier] = browser
            }
            .values
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    static func browser(bundleIdentifier: String, in browsers: [BrowserApp]) -> BrowserApp? {
        browsers.first { $0.bundleIdentifier == bundleIdentifier }
    }

    private static func urlsForHTTPApplications() -> [URL] {
        guard let url = URL(string: "https://example.com") else {
            return []
        }

        if #available(macOS 12.0, *) {
            return NSWorkspace.shared.urlsForApplications(toOpen: url)
        }

        guard let copiedURLs = LSCopyApplicationURLsForURL(url as CFURL, .all)?.takeRetainedValue() as? [URL] else {
            return []
        }

        return copiedURLs
    }

    private static func browserApp(_ url: URL) -> BrowserApp? {
        guard let bundle = Bundle(url: url),
              let bundleIdentifier = bundle.bundleIdentifier else {
            return nil
        }

        let displayName = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        let bundleName = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
        let fileName = url.deletingPathExtension().lastPathComponent

        return BrowserApp(
            name: displayName ?? bundleName ?? fileName,
            bundleIdentifier: bundleIdentifier,
            path: url.path
        )
    }

    private static let knownBrowsers = [
        BrowserApp(name: "Safari", bundleIdentifier: "com.apple.Safari"),
        BrowserApp(name: "Atlas", bundleIdentifier: "company.thebrowser.Atlas"),
        BrowserApp(name: "Google Chrome", bundleIdentifier: "com.google.Chrome"),
        BrowserApp(name: "Microsoft Edge", bundleIdentifier: "com.microsoft.edgemac"),
        BrowserApp(name: "Firefox", bundleIdentifier: "org.mozilla.firefox"),
        BrowserApp(name: "Brave Browser", bundleIdentifier: "com.brave.Browser"),
        BrowserApp(name: "Arc", bundleIdentifier: "company.thebrowser.Browser"),
        BrowserApp(name: "Opera", bundleIdentifier: "com.operasoftware.Opera"),
        BrowserApp(name: "Vivaldi", bundleIdentifier: "com.vivaldi.Vivaldi"),
        BrowserApp(name: "Orion", bundleIdentifier: "com.kagi.kagimacOS"),
        BrowserApp(name: "DuckDuckGo", bundleIdentifier: "com.duckduckgo.macos.browser")
    ]
}
