import AppKit
import Foundation
import MultiBrowserHubCore

enum URLDispatcher {
    static func open(_ url: URL, withBundleIdentifier bundleIdentifier: String, profile: String? = nil) {
        if let profile, openWithProfile(url, bundleIdentifier: bundleIdentifier, profile: profile) {
            return
        }

        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            NSWorkspace.shared.open(url)
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: configuration)
    }

    private static func openWithProfile(_ url: URL, bundleIdentifier: String, profile: String) -> Bool {
        guard chromiumBundleIdentifiers.contains(bundleIdentifier),
              let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier),
              let executableURL = executableURL(for: appURL) else {
            return false
        }

        let process = Process()
        process.executableURL = executableURL
        process.arguments = [
            "--profile-directory=\(profile)",
            url.absoluteString
        ]

        do {
            try process.run()
            return true
        } catch {
            return false
        }
    }

    private static func executableURL(for appURL: URL) -> URL? {
        guard let bundle = Bundle(url: appURL),
              let executableURL = bundle.executableURL else {
            return nil
        }

        return executableURL
    }

    private static let chromiumBundleIdentifiers: Set<String> = [
        "com.google.Chrome",
        "com.google.Chrome.canary",
        "com.microsoft.edgemac",
        "com.microsoft.edgemac.Canary",
        "com.brave.Browser",
        "com.brave.Browser.beta",
        "com.vivaldi.Vivaldi",
        "com.operasoftware.Opera",
        "company.thebrowser.Browser",
        "company.thebrowser.Atlas"
    ]
}
