import AppKit
import Foundation
import MultiBrowserHubCore

enum SourceAppResolver {
    static func frontmostApplication(excludingOwnBundleID ownBundleID: String) -> SourceAppInfo? {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return nil
        }

        return sourceAppInfo(from: app, excludingOwnBundleID: ownBundleID)
    }

    static func sourceAppInfo(
        from event: NSAppleEventDescriptor,
        excludingOwnBundleID ownBundleID: String,
        fallback: SourceAppInfo?
    ) -> SourceAppInfo? {
        guard let pid = event.attributeDescriptor(forKeyword: keySenderPIDAttr)?.int32Value,
              let app = NSRunningApplication(processIdentifier: pid),
              let sourceApp = sourceAppInfo(from: app, excludingOwnBundleID: ownBundleID) else {
            return fallback
        }

        return sourceApp
    }

    private static func sourceAppInfo(
        from app: NSRunningApplication,
        excludingOwnBundleID ownBundleID: String
    ) -> SourceAppInfo? {
        if app.bundleIdentifier == ownBundleID {
            return nil
        }

        return SourceAppInfo(
            name: app.localizedName,
            bundleIdentifier: app.bundleIdentifier,
            path: app.bundleURL?.path
        )
    }
}
