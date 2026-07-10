import Foundation

enum BrowserProfileLocator {
    static func profiles(for bundleIdentifier: String) -> [BrowserProfile] {
        guard let localStateURL = localStateURL(for: bundleIdentifier),
              let data = try? Data(contentsOf: localStateURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let profile = json["profile"] as? [String: Any],
              let infoCache = profile["info_cache"] as? [String: Any] else {
            return []
        }

        return infoCache.compactMap { directory, value in
            guard let item = value as? [String: Any] else {
                return nil
            }

            let name = item["name"] as? String
            let userName = item["user_name"] as? String

            return BrowserProfile(
                directory: directory,
                displayName: (name?.isEmpty == false ? name : directory) ?? directory,
                userName: userName
            )
        }
        .sorted { left, right in
            if left.directory == "Default" {
                return true
            }

            if right.directory == "Default" {
                return false
            }

            return left.displayName.localizedCaseInsensitiveCompare(right.displayName) == .orderedAscending
        }
    }

    private static func localStateURL(for bundleIdentifier: String) -> URL? {
        guard let relativePath = localStateRelativePaths[bundleIdentifier] else {
            return nil
        }

        return FileManager.default
            .homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support", isDirectory: true)
            .appendingPathComponent(relativePath, isDirectory: false)
    }

    private static let localStateRelativePaths: [String: String] = [
        "com.google.Chrome": "Google/Chrome/Local State",
        "com.google.Chrome.canary": "Google/Chrome Canary/Local State",
        "com.microsoft.edgemac": "Microsoft Edge/Local State",
        "com.microsoft.edgemac.Canary": "Microsoft Edge Canary/Local State",
        "com.brave.Browser": "BraveSoftware/Brave-Browser/Local State",
        "com.brave.Browser.beta": "BraveSoftware/Brave-Browser-Beta/Local State",
        "com.vivaldi.Vivaldi": "Vivaldi/Local State",
        "com.operasoftware.Opera": "com.operasoftware.Opera/Local State",
        "company.thebrowser.Browser": "Arc/User Data/Local State",
        "company.thebrowser.Atlas": "Atlas/User Data/Local State"
    ]
}
