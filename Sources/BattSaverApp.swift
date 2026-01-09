import SwiftUI
import AppKit

@main
struct BattSaverApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            PreferencesView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var menuBarController: MenuBarController!
    var powerMonitor: PowerMonitor!
    var processWatcher: ProcessWatcher!
    var appTerminator: AppTerminator!
    var preferences: Preferences!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon - menu bar app only
        NSApp.setActivationPolicy(.accessory)
        
        // Initialize components
        preferences = Preferences()
        powerMonitor = PowerMonitor()
        processWatcher = ProcessWatcher(preferences: preferences)
        appTerminator = AppTerminator()
        menuBarController = MenuBarController(
            powerMonitor: powerMonitor,
            processWatcher: processWatcher,
            appTerminator: appTerminator,
            preferences: preferences
        )
        
        // Start monitoring
        powerMonitor.startMonitoring()
        
        // Set up battery state change handler
        powerMonitor.onBatteryStateChange = { [weak self] isOnBattery in
            if isOnBattery {
                self?.processWatcher.startWatching()
            } else {
                self?.processWatcher.stopWatching()
            }
        }
        
        // Set up power hog detection handler
        processWatcher.onPowerHogDetected = { [weak self] process in
            self?.showPowerHogAlert(for: process)
        }
        
        print("BattSaver started successfully")
    }
    
    private func showPowerHogAlert(for process: ProcessInfo) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "High Power Usage Detected"
            alert.informativeText = "\(process.name) is using \(String(format: "%.1f", process.cpuUsage))% CPU.\n\nWould you like to quit this app to save battery?"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "Quit App")
            alert.addButton(withTitle: "Ignore")
            alert.addButton(withTitle: "Ignore for 1 Hour")
            
            let response = alert.runModal()
            
            switch response {
            case .alertFirstButtonReturn:
                self.appTerminator.terminateApp(bundleIdentifier: process.bundleIdentifier, name: process.name)
            case .alertThirdButtonReturn:
                self.processWatcher.ignoreProcess(process.bundleIdentifier, for: 3600)
            default:
                break
            }
        }
    }
}
