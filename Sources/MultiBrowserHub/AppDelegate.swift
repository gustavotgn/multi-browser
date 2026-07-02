import AppKit
import Foundation
import MultiBrowserHubCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = SettingsViewModel()
    private var settingsWindow: NSWindow?
    private var handledURLDuringLaunch = false
    private var keyDownMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installKeyboardShortcuts()

        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self, !self.handledURLDuringLaunch else {
                return
            }

            self.handleManualLaunch()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSAppleEventManager.shared().removeEventHandler(
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )

        if let keyDownMonitor {
            NSEvent.removeMonitor(keyDownMonitor)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            handleManualLaunch()
        }

        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else {
            return
        }

        routeIncomingURL(url, sourceApp: nil)
    }

    @objc private func handleGetURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent replyEvent: NSAppleEventDescriptor) {
        guard let rawURL = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: rawURL) else {
            return
        }

        routeIncomingURL(url, sourceApp: sourceAppInfo(from: event))
    }

    private func routeIncomingURL(_ url: URL, sourceApp: SourceAppInfo?) {
        handledURLDuringLaunch = true
        settingsWindow?.close()
        settingsWindow = nil
        model.handleIncomingURL(url, sourceApp: sourceApp)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            NSApp.terminate(nil)
        }
    }

    private func installKeyboardShortcuts() {
        keyDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let isCommandQ = event.modifierFlags.intersection(.deviceIndependentFlagsMask).contains(.command)
                && event.charactersIgnoringModifiers?.lowercased() == "q"

            if isCommandQ {
                NSApp.terminate(nil)
                return nil
            }

            return event
        }
    }

    private func handleManualLaunch() {
        if AppMover.shouldOfferMove() {
            showMoveToApplicationsPrompt()
        } else {
            showSettingsWindow(activate: true)
        }
    }

    private func showMoveToApplicationsPrompt() {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.messageText = "Move Multi Browser Hub to Applications?"
        alert.informativeText = "Multi Browser Hub works best from the Applications folder. The app can copy itself there now, then reopen from Applications."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Move to Applications")
        alert.addButton(withTitle: "Open Here")
        alert.addButton(withTitle: "Quit")

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            do {
                try AppMover.moveToApplicationsAndRelaunch()
            } catch {
                showMoveFailedPrompt(error: error)
                showSettingsWindow(activate: true)
            }
        case .alertSecondButtonReturn:
            showSettingsWindow(activate: true)
        default:
            NSApp.terminate(nil)
        }
    }

    private func showMoveFailedPrompt(error: Error) {
        let alert = NSAlert()
        alert.messageText = "Could not move to Applications"
        alert.informativeText = error.localizedDescription
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open Here")
        alert.runModal()
    }

    private func showSettingsWindow(activate: Bool) {
        model.refreshDefaultBrowserStatus()
        model.reloadBrowsers()

        if settingsWindow == nil {
            let hostingController = NSHostingController(rootView: SettingsView(model: model))
            let window = NSWindow(contentViewController: hostingController)
            window.title = "Multi Browser Hub"
            window.setContentSize(NSSize(width: 960, height: 620))
            window.minSize = NSSize(width: 860, height: 560)
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.moveToActiveSpace]
            window.level = .floating
            window.center()
            settingsWindow = window
        }

        settingsWindow?.orderFrontRegardless()
        settingsWindow?.makeKeyAndOrderFront(nil)

        if activate {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func sourceAppInfo(from event: NSAppleEventDescriptor) -> SourceAppInfo? {
        guard let pid = event.attributeDescriptor(forKeyword: keySenderPIDAttr)?.int32Value,
              let runningApplication = NSRunningApplication(processIdentifier: pid) else {
            return nil
        }

        return SourceAppInfo(
            name: runningApplication.localizedName,
            bundleIdentifier: runningApplication.bundleIdentifier,
            path: runningApplication.bundleURL?.path
        )
    }
}
