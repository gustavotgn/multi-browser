import AppKit
import CoreServices
import Foundation

enum DefaultBrowserManager {
    static let bundleIdentifier = "com.gustavotorres.MultiBrowserHub"

    static func isDefaultBrowser() -> Bool {
        defaultHandler(for: "http") == bundleIdentifier
            && defaultHandler(for: "https") == bundleIdentifier
    }

    static func setAsDefaultBrowser() throws {
        try setDefaultHandler(for: "http")
        try setDefaultHandler(for: "https")
    }

    static func defaultHandler(for scheme: String) -> String? {
        guard let url = URL(string: "\(scheme)://example.com"),
              let appURL = NSWorkspace.shared.urlForApplication(toOpen: url),
              let bundle = Bundle(url: appURL) else {
            return nil
        }

        return bundle.bundleIdentifier
    }

    private static func setDefaultHandler(for scheme: String) throws {
        let status = LSSetDefaultHandlerForURLScheme(
            scheme as CFString,
            bundleIdentifier as CFString
        )

        guard status == noErr else {
            throw DefaultBrowserError.schemeUpdateFailed(scheme: scheme, status: status)
        }
    }
}

enum DefaultBrowserError: LocalizedError {
    case schemeUpdateFailed(scheme: String, status: OSStatus)

    var errorDescription: String? {
        switch self {
        case .schemeUpdateFailed(let scheme, let status):
            "Could not update \(scheme) default browser. LaunchServices returned \(status)."
        }
    }
}
