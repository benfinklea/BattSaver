import SwiftUI
import AppKit

class MenuBarController {
    private var statusItem: NSStatusItem
    private var powerMonitor: PowerMonitor
    private var processWatcher: ProcessWatcher
    private var appTerminator: AppTerminator
    private var preferences: Preferences
    
    init(powerMonitor: PowerMonitor, processWatcher: ProcessWatcher, appTerminator: AppTerminator, preferences: Preferences) {
        self.powerMonitor = powerMonitor
        self.processWatcher = processWatcher
        self.appTerminator = appTerminator
        self.preferences = preferences
        
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        setupMenu()
        updateStatusIcon()
        
        // Update icon when battery state changes
        powerMonitor.onBatteryStateChange = { [weak self] _ in
            self?.updateStatusIcon()
        }
    }
    
    private func setupMenu() {
        let menu = NSMenu()
        
        // Battery status header
        let batteryItem = NSMenuItem(title: "Battery Status", action: nil, keyEquivalent: "")
        batteryItem.isEnabled = false
        menu.addItem(batteryItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Top processes submenu
        let processesItem = NSMenuItem(title: "Top Power Users", action: nil, keyEquivalent: "")
        let processesSubmenu = NSMenu()
        processesItem.submenu = processesSubmenu
        menu.addItem(processesItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Monitoring status
        let monitoringItem = NSMenuItem(title: "Monitoring: Active", action: nil, keyEquivalent: "")
        monitoringItem.isEnabled = false
        menu.addItem(monitoringItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Preferences
        let prefsItem = NSMenuItem(title: "Preferences...", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.target = self
        menu.addItem(prefsItem)
        
        // About
        let aboutItem = NSMenuItem(title: "About BattSaver", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(title: "Quit BattSaver", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        
        statusItem.menu = menu
        
        // Update menu before showing
        menu.delegate = MenuDelegate(controller: self)
    }
    
    func updateMenu() {
        guard let menu = statusItem.menu else { return }
        
        // Update battery status
        let info = powerMonitor.getBatteryInfo()
        if let batteryItem = menu.item(at: 0) {
            var status = info.isOnBattery ? "🔋 On Battery" : "🔌 Plugged In"
            status += " - \(info.level)%"
            if let time = info.timeRemaining, info.isOnBattery {
                let hours = time / 60
                let minutes = time % 60
                status += " (\(hours)h \(minutes)m remaining)"
            }
            batteryItem.title = status
        }
        
        // Update monitoring status
        if let monitoringItem = menu.item(withTitle: "Monitoring: Active") ?? menu.item(withTitle: "Monitoring: Paused") {
            monitoringItem.title = info.isOnBattery ? "Monitoring: Active" : "Monitoring: Paused (on AC)"
        }
        
        // Update top processes
        if let processesItem = menu.item(withTitle: "Top Power Users"),
           let submenu = processesItem.submenu {
            submenu.removeAllItems()
            
            let topProcesses = processWatcher.getTopProcesses(limit: 5)
            if topProcesses.isEmpty {
                let emptyItem = NSMenuItem(title: "No apps running", action: nil, keyEquivalent: "")
                emptyItem.isEnabled = false
                submenu.addItem(emptyItem)
            } else {
                for process in topProcesses {
                    let cpuStr = String(format: "%.1f%%", process.cpuUsage)
                    let item = NSMenuItem(title: "\(process.name): \(cpuStr)", action: #selector(killProcess(_:)), keyEquivalent: "")
                    item.target = self
                    item.representedObject = process
                    submenu.addItem(item)
                }
            }
        }
    }
    
    private func updateStatusIcon() {
        if let button = statusItem.button {
            let info = powerMonitor.getBatteryInfo()
            
            // Use SF Symbols for the icon
            let iconName: String
            if info.isOnBattery {
                if info.level > 75 {
                    iconName = "battery.100"
                } else if info.level > 50 {
                    iconName = "battery.75"
                } else if info.level > 25 {
                    iconName = "battery.50"
                } else {
                    iconName = "battery.25"
                }
            } else {
                iconName = "battery.100.bolt"
            }
            
            if let image = NSImage(systemSymbolName: iconName, accessibilityDescription: "BattSaver") {
                image.isTemplate = true
                button.image = image
            } else {
                // Fallback to text if SF Symbols not available
                button.title = info.isOnBattery ? "🔋" : "🔌"
            }
        }
    }
    
    @objc private func openPreferences() {
        NSApp.activate(ignoringOtherApps: true)
        if #available(macOS 13.0, *) {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        } else {
            NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        }
    }
    
    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "BattSaver"
        alert.informativeText = "Version 1.0\n\nBattSaver monitors your battery and helps you close power-hungry apps to extend battery life.\n\n© 2026 Ben Finklea"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
    
    @objc private func killProcess(_ sender: NSMenuItem) {
        guard let process = sender.representedObject as? ProcessInfo else { return }
        
        let alert = NSAlert()
        alert.messageText = "Quit \(process.name)?"
        alert.informativeText = "This will close \(process.name) to save battery power."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Quit App")
        alert.addButton(withTitle: "Cancel")
        
        if alert.runModal() == .alertFirstButtonReturn {
            appTerminator.terminateApp(bundleIdentifier: process.bundleIdentifier, name: process.name)
        }
    }
}

class MenuDelegate: NSObject, NSMenuDelegate {
    weak var controller: MenuBarController?
    
    init(controller: MenuBarController) {
        self.controller = controller
    }
    
    func menuWillOpen(_ menu: NSMenu) {
        controller?.updateMenu()
    }
}
