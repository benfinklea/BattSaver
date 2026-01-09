import Foundation
import AppKit

struct ProcessInfo: Identifiable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String
    let cpuUsage: Double
    let memoryUsage: UInt64 // in bytes
}

class ProcessWatcher {
    var onPowerHogDetected: ((ProcessInfo) -> Void)?
    private var timer: Timer?
    private var preferences: Preferences
    private var ignoredProcesses: [String: Date] = [:] // bundleId -> ignore until date
    
    // System processes to always ignore
    private let systemProcesses = Set([
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.WindowServer",
        "com.apple.loginwindow",
        "com.apple.SystemUIServer",
        "com.apple.controlcenter",
        "com.apple.notificationcenterui"
    ])
    
    init(preferences: Preferences) {
        self.preferences = preferences
    }
    
    func startWatching() {
        print("Starting process watcher (checking every \(preferences.checkInterval) minutes)")
        
        // Check immediately
        checkProcesses()
        
        // Then check periodically
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(preferences.checkInterval * 60), repeats: true) { [weak self] _ in
            self?.checkProcesses()
        }
        RunLoop.current.add(timer!, forMode: .common)
    }
    
    func stopWatching() {
        print("Stopping process watcher")
        timer?.invalidate()
        timer = nil
    }
    
    func ignoreProcess(_ bundleIdentifier: String, for seconds: TimeInterval) {
        ignoredProcesses[bundleIdentifier] = Date().addingTimeInterval(seconds)
    }
    
    private func checkProcesses() {
        // Clean up expired ignores
        let now = Date()
        ignoredProcesses = ignoredProcesses.filter { $0.value > now }
        
        // Get running applications with CPU usage
        let processes = getRunningProcesses()
        
        // Find power hogs
        for process in processes {
            if process.cpuUsage >= preferences.cpuThreshold {
                // Check if ignored
                if systemProcesses.contains(process.bundleIdentifier) {
                    continue
                }
                if let ignoreUntil = ignoredProcesses[process.bundleIdentifier], ignoreUntil > now {
                    continue
                }
                
                print("Power hog detected: \(process.name) using \(process.cpuUsage)% CPU")
                onPowerHogDetected?(process)
                break // Only alert for one at a time
            }
        }
    }
    
    private func getRunningProcesses() -> [ProcessInfo] {
        var processes: [ProcessInfo] = []
        
        // Get all running applications
        let runningApps = NSWorkspace.shared.runningApplications
        
        // Get CPU usage via ps command
        let task = Process()
        task.launchPath = "/bin/ps"
        task.arguments = ["-axo", "pid,%cpu,rss"]
        
        let pipe = Pipe()
        task.standardOutput = pipe
        
        do {
            try task.run()
            task.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: data, encoding: .utf8) else { return [] }
            
            // Parse ps output into dictionary
            var cpuByPid: [pid_t: Double] = [:]
            var memByPid: [pid_t: UInt64] = [:]
            
            let lines = output.components(separatedBy: "\n")
            for line in lines.dropFirst() { // Skip header
                let components = line.split(separator: " ", omittingEmptySubsequences: true)
                if components.count >= 3,
                   let pid = pid_t(components[0]),
                   let cpu = Double(components[1]),
                   let mem = UInt64(components[2]) {
                    cpuByPid[pid] = cpu
                    memByPid[pid] = mem * 1024 // Convert KB to bytes
                }
            }
            
            // Match with running applications
            for app in runningApps {
                guard let bundleId = app.bundleIdentifier,
                      let name = app.localizedName else { continue }
                
                let pid = app.processIdentifier
                let cpu = cpuByPid[pid] ?? 0
                let mem = memByPid[pid] ?? 0
                
                processes.append(ProcessInfo(
                    id: pid,
                    name: name,
                    bundleIdentifier: bundleId,
                    cpuUsage: cpu,
                    memoryUsage: mem
                ))
            }
        } catch {
            print("Error getting process info: \(error)")
        }
        
        // Sort by CPU usage descending
        return processes.sorted { $0.cpuUsage > $1.cpuUsage }
    }
    
    func getTopProcesses(limit: Int = 5) -> [ProcessInfo] {
        return Array(getRunningProcesses().prefix(limit))
    }
}
