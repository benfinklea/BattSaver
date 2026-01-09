import Foundation
import SwiftUI

class Preferences: ObservableObject {
    private let defaults = UserDefaults.standard
    
    // Keys
    private enum Keys {
        static let checkInterval = "checkInterval"
        static let cpuThreshold = "cpuThreshold"
        static let launchAtLogin = "launchAtLogin"
        static let showNotifications = "showNotifications"
        static let ignoredApps = "ignoredApps"
    }
    
    /// How often to check for power hogs (in minutes)
    @Published var checkInterval: Int {
        didSet {
            defaults.set(checkInterval, forKey: Keys.checkInterval)
        }
    }
    
    /// CPU usage threshold to trigger alert (percentage)
    @Published var cpuThreshold: Double {
        didSet {
            defaults.set(cpuThreshold, forKey: Keys.cpuThreshold)
        }
    }
    
    /// Launch BattSaver at login
    @Published var launchAtLogin: Bool {
        didSet {
            defaults.set(launchAtLogin, forKey: Keys.launchAtLogin)
            updateLoginItem()
        }
    }
    
    /// Show system notifications
    @Published var showNotifications: Bool {
        didSet {
            defaults.set(showNotifications, forKey: Keys.showNotifications)
        }
    }
    
    /// List of app bundle IDs to always ignore
    @Published var ignoredApps: [String] {
        didSet {
            defaults.set(ignoredApps, forKey: Keys.ignoredApps)
        }
    }
    
    init() {
        // Load saved preferences or use defaults
        self.checkInterval = defaults.object(forKey: Keys.checkInterval) as? Int ?? 5
        self.cpuThreshold = defaults.object(forKey: Keys.cpuThreshold) as? Double ?? 25.0
        self.launchAtLogin = defaults.bool(forKey: Keys.launchAtLogin)
        self.showNotifications = defaults.object(forKey: Keys.showNotifications) as? Bool ?? true
        self.ignoredApps = defaults.stringArray(forKey: Keys.ignoredApps) ?? []
    }
    
    private func updateLoginItem() {
        // Note: Full implementation requires SMAppService (macOS 13+) or 
        // LoginItems helper app for older macOS versions
        // This is a placeholder - implement based on target macOS version
        print("Login item preference set to: \(launchAtLogin)")
    }
    
    func addIgnoredApp(_ bundleId: String) {
        if !ignoredApps.contains(bundleId) {
            ignoredApps.append(bundleId)
        }
    }
    
    func removeIgnoredApp(_ bundleId: String) {
        ignoredApps.removeAll { $0 == bundleId }
    }
    
    func resetToDefaults() {
        checkInterval = 5
        cpuThreshold = 25.0
        launchAtLogin = false
        showNotifications = true
        ignoredApps = []
    }
}

struct PreferencesView: View {
    @StateObject private var preferences = Preferences()
    
    var body: some View {
        Form {
            Section("Monitoring") {
                Picker("Check every", selection: $preferences.checkInterval) {
                    Text("1 minute").tag(1)
                    Text("2 minutes").tag(2)
                    Text("5 minutes").tag(5)
                    Text("10 minutes").tag(10)
                    Text("15 minutes").tag(15)
                }
                
                HStack {
                    Text("CPU threshold: \(Int(preferences.cpuThreshold))%")
                    Slider(value: $preferences.cpuThreshold, in: 10...50, step: 5)
                }
                .help("Alert when an app uses more than this CPU percentage")
            }
            
            Section("General") {
                Toggle("Launch at login", isOn: $preferences.launchAtLogin)
                Toggle("Show notifications", isOn: $preferences.showNotifications)
            }
            
            Section("Ignored Apps") {
                if preferences.ignoredApps.isEmpty {
                    Text("No apps ignored")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(preferences.ignoredApps, id: \.self) { bundleId in
                        HStack {
                            Text(bundleId)
                            Spacer()
                            Button("Remove") {
                                preferences.removeIgnoredApp(bundleId)
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }
            
            Section {
                Button("Reset to Defaults") {
                    preferences.resetToDefaults()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 350)
        .padding()
    }
}
