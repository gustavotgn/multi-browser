import Foundation

struct BrowserProfile: Identifiable, Hashable {
    var id: String { directory }
    var directory: String
    var displayName: String
    var userName: String?

    var label: String {
        if let userName, !userName.isEmpty {
            return "\(displayName) (\(directory), \(userName))"
        }

        return "\(displayName) (\(directory))"
    }
}
