import AppKit
import Foundation
import MultiBrowserHubCore

enum AppMover {
    static var currentAppURL: URL {
        Bundle.main.bundleURL
    }

    static var applicationsURL: URL {
        URL(fileURLWithPath: "/Applications", isDirectory: true)
    }

    static var destinationURL: URL {
        applicationsURL.appendingPathComponent(currentAppURL.lastPathComponent, isDirectory: true)
    }

    static func shouldOfferMove() -> Bool {
        AppLocation.shouldOfferMoveToApplications(for: currentAppURL)
    }

    @MainActor
    static func moveToApplicationsAndRelaunch() throws {
        let fileManager = FileManager.default
        let sourceURL = currentAppURL
        let targetURL = destinationURL

        if fileManager.fileExists(atPath: targetURL.path) {
            try fileManager.removeItem(at: targetURL)
        }

        try fileManager.copyItem(at: sourceURL, to: targetURL)
        try relaunchInstalledApp(at: targetURL)
        NSApp.terminate(nil)
    }

    private static func relaunchInstalledApp(at targetURL: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-n", targetURL.path]
        try process.run()
    }
}
