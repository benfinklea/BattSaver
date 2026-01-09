import Foundation
import AppKit

class AppTerminator {
    
    /// Terminate an app gracefully using NSWorkspace
    /// Falls back to AppleScript if NSWorkspace fails
    func terminateApp(bundleIdentifier: String, name: String) {
        print("Attempting to terminate \(name) (\(bundleIdentifier))")
        
        // First try: NSWorkspace terminate (graceful)
        if terminateViaWorkspace(bundleIdentifier: bundleIdentifier) {
            print("Successfully terminated \(name) via NSWorkspace")
            return
        }
        
        // Second try: AppleScript (also graceful, asks app to quit)
        if terminateViaAppleScript(name: name) {
            print("Successfully terminated \(name) via AppleScript")
            return
        }
        
        // Third try: SIGTERM via kill command (still graceful)
        if terminateViaSIGTERM(bundleIdentifier: bundleIdentifier) {
            print("Successfully terminated \(name) via SIGTERM")
            return
        }
        
        print("Failed to terminate \(name)")
        showTerminationFailedAlert(name: name)
    }
    
    private func terminateViaWorkspace(bundleIdentifier: String) -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications
        
        for app in runningApps {
            if app.bundleIdentifier == bundleIdentifier {
                return app.terminate()
            }
        }
        return false
    }
    
    private func terminateViaAppleScript(name: String) -> Bool {
        let script = """
        tell application "\(name)"
            quit
        end tell
        """
        
        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
            if error == nil {
                return true
            }
        }
        return false
    }
    
    private func terminateViaSIGTERM(bundleIdentifier: String) -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications
        
        for app in runningApps {
            if app.bundleIdentifier == bundleIdentifier {
                let pid = app.processIdentifier
                let result = kill(pid, SIGTERM)
                return result == 0
            }
        }
        return false
    }
    
    private func showTerminationFailedAlert(name: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "Could Not Quit \(name)"
            alert.informativeText = "BattSaver was unable to quit \(name). The app may be unresponsive. You can try force-quitting it from Activity Monitor."
            alert.alertStyle = .warning
            alert.addButton(withTitle: "Open Activity Monitor")
            alert.addButton(withTitle: "OK")
            
            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.launchApplication("Activity Monitor")
            }
        }
    }
    
    /// Force quit an app (use with caution - may cause data loss)
    func forceTerminateApp(bundleIdentifier: String, name: String) {
        print("Force terminating \(name)")
        
        let runningApps = NSWorkspace.shared.runningApplications
        
        for app in runningApps {
            if app.bundleIdentifier == bundleIdentifier {
                // Try forceTerminate first
                if app.forceTerminate() {
                    print("Successfully force terminated \(name)")
                    return
                }
                
                // Fall back to SIGKILL
                let pid = app.processIdentifier
                kill(pid, SIGKILL)
                print("Sent SIGKILL to \(name)")
                return
            }
        }
    }
}
