import Foundation

public enum AppLocation {
    public static func isInApplications(_ appURL: URL) -> Bool {
        let standardizedPath = appURL.standardizedFileURL.path
        return standardizedPath.hasPrefix("/Applications/")
            || standardizedPath.contains("/Applications/")
    }

    public static func shouldOfferMoveToApplications(for appURL: URL) -> Bool {
        !isInApplications(appURL)
    }
}
