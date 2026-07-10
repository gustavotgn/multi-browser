import SwiftUI
import MultiBrowserHubCore

struct SettingsView: View {
    @ObservedObject var model: SettingsViewModel

    var body: some View {
        HSplitView {
            ruleList
                .frame(minWidth: 340, idealWidth: 420)

            editor
                .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 860, minHeight: 560)
        .toolbar {
            ToolbarItemGroup {
                Button(action: model.addRule) {
                    Label("Add Rule", systemImage: "plus")
                }

                Button(action: model.removeSelectedRule) {
                    Label("Remove Rule", systemImage: "trash")
                }
                .disabled(model.selectedRuleID == nil)
            }
        }
        .onAppear {
            model.refreshDefaultBrowserStatus()
        }
    }

    private var ruleList: some View {
        VStack(spacing: 0) {
            List(selection: $model.selectedRuleID) {
                ForEach(Array(model.rules.enumerated()), id: \.element.id) { index, rule in
                    RuleRow(index: index + 1, rule: rule)
                        .tag(rule.id)
                }
            }

            Divider()

            HStack {
                Button(action: model.moveSelectedRuleUp) {
                    Image(systemName: "arrow.up")
                }
                .help("Increase priority")
                .disabled(model.selectedRuleID == nil)

                Button(action: model.moveSelectedRuleDown) {
                    Image(systemName: "arrow.down")
                }
                .help("Decrease priority")
                .disabled(model.selectedRuleID == nil)

                Spacer()

                Text("\(model.rules.count) rules")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }
            .padding(12)
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            if let selectedRule = model.selectedRule {
                RuleEditor(
                    rule: selectedRule,
                    browsers: model.browsers,
                    profiles: model.profiles(for: selectedRule.browserBundleIdentifier)
                ) { change in
                    switch change {
                    case .pattern(let pattern):
                        model.updateSelectedRule(pattern: pattern)
                    case .sourceAppPattern(let sourceAppPattern):
                        model.updateSelectedRule(sourceAppPattern: sourceAppPattern)
                    case .browser(let bundleIdentifier):
                        model.updateSelectedRule(browserBundleIdentifier: bundleIdentifier)
                    case .profile(let profile):
                        model.updateSelectedRule(browserProfile: profile)
                    case .enabled(let isEnabled):
                        model.updateSelectedRule(isEnabled: isEnabled)
                    }
                }
            } else {
                ContentUnavailableView("No Rule Selected", systemImage: "list.bullet.rectangle", description: Text("Create a rule or select one from the list."))
            }

            Divider()

            defaultBrowserPanel
            fallbackPicker
            testPanel

            Spacer()

            if !model.statusMessage.isEmpty {
                Text(model.statusMessage)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Multi Browser Hub")
                .font(.largeTitle.weight(.semibold))

            Text("Rules run from top to bottom. The first enabled rule where the URL contains the pattern chooses the browser.")
                .foregroundStyle(.secondary)
        }
    }

    private var defaultBrowserPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Default Browser")
                .font(.headline)

            HStack(spacing: 10) {
                Image(systemName: model.isDefaultBrowser ? "checkmark.circle.fill" : "exclamationmark.circle")
                    .foregroundStyle(model.isDefaultBrowser ? .green : .orange)

                Text(model.isDefaultBrowser ? "Multi Browser Hub is the default browser." : "Multi Browser Hub is not the default browser.")
                    .foregroundStyle(.secondary)

                Spacer()

                Button(action: model.requestDefaultBrowser) {
                    Label("Make Default", systemImage: "globe")
                }
                .disabled(model.isDefaultBrowser)
            }
        }
    }

    private var fallbackPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Fallback Browser")
                .font(.headline)

            Picker("Fallback Browser", selection: Binding(
                get: { model.fallbackBrowserBundleIdentifier },
                set: { model.updateFallbackBrowser($0) }
            )) {
                ForEach(model.browsers) { browser in
                    Text(browser.name).tag(browser.bundleIdentifier)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 320)
        }
    }

    private var testPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Test URL")
                .font(.headline)

            HStack(spacing: 8) {
                TextField("https://example.com/path", text: $model.testURL)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(model.testCurrentURL)

                Button(action: model.testCurrentURL) {
                    Label("Test", systemImage: "checkmark.circle")
                }
            }

            TextField("Optional source app, for example Slack or com.tinyspeck.slackmacgap", text: $model.testSourceApp)
                .textFieldStyle(.roundedBorder)
                .onSubmit(model.testCurrentURL)

            Text(model.testResult)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

private struct RuleRow: View {
    var index: Int
    var rule: BrowserRule

    var body: some View {
        HStack(spacing: 10) {
            Text("\(index)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .trailing)

            VStack(alignment: .leading, spacing: 3) {
                Text(rule.pattern.isEmpty ? "Empty pattern" : rule.pattern)
                    .lineLimit(1)
                    .foregroundStyle(rule.isEnabled ? .primary : .secondary)

                Text(rule.browserName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if !rule.sourceAppPattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("from \(rule.sourceAppPattern)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Image(systemName: rule.isEnabled ? "checkmark.circle.fill" : "pause.circle")
                .foregroundStyle(rule.isEnabled ? .green : .secondary)
        }
        .padding(.vertical, 5)
    }
}

private enum RuleEditorChange {
    case pattern(String)
    case sourceAppPattern(String)
    case browser(String)
    case profile(String)
    case enabled(Bool)
}

private struct RuleEditor: View {
    var rule: BrowserRule
    var browsers: [BrowserApp]
    var profiles: [BrowserProfile]
    var onChange: (RuleEditorChange) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Selected Rule")
                .font(.headline)

            Toggle("Enabled", isOn: Binding(
                get: { rule.isEnabled },
                set: { onChange(.enabled($0)) }
            ))

            VStack(alignment: .leading, spacing: 6) {
                Text("URL contains")
                    .font(.callout.weight(.medium))

                TextField("github.com/company", text: Binding(
                    get: { rule.pattern },
                    set: { onChange(.pattern($0)) }
                ))
                .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Source app contains")
                    .font(.callout.weight(.medium))

                TextField("Optional: Slack, Mail, com.apple.mail", text: Binding(
                    get: { rule.sourceAppPattern },
                    set: { onChange(.sourceAppPattern($0)) }
                ))
                .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Open with")
                    .font(.callout.weight(.medium))

                Picker("Open with", selection: Binding(
                    get: { rule.browserBundleIdentifier },
                    set: { onChange(.browser($0)) }
                )) {
                    ForEach(browsers) { browser in
                        Text(browser.name).tag(browser.bundleIdentifier)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 320)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Browser profile")
                    .font(.callout.weight(.medium))

                Picker("Browser profile", selection: Binding(
                    get: { rule.browserProfile },
                    set: { onChange(.profile($0)) }
                )) {
                    Text("Default browser behavior").tag("")

                    ForEach(profileOptions) { profile in
                        Text(profile.label).tag(profile.directory)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 420)
            }
        }
    }

    private var profileOptions: [BrowserProfile] {
        let trimmedProfile = rule.browserProfile.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedProfile.isEmpty,
              !profiles.contains(where: { $0.directory == trimmedProfile }) else {
            return profiles
        }

        return profiles + [
            BrowserProfile(directory: trimmedProfile, displayName: "Custom", userName: nil)
        ]
    }
}
