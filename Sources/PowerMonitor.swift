import Foundation
import IOKit.ps

class PowerMonitor {
    var onBatteryStateChange: ((Bool) -> Void)?
    private var timer: Timer?
    private(set) var isOnBattery: Bool = false
    private(set) var batteryLevel: Int = 100
    private(set) var timeRemaining: Int? // minutes
    
    func startMonitoring() {
        // Check immediately
        updateBatteryState()
        
        // Then check every 30 seconds
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.updateBatteryState()
        }
        RunLoop.current.add(timer!, forMode: .common)
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    private func updateBatteryState() {
        let previousState = isOnBattery
        
        // Get power source info using IOKit
        guard let powerSources = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sourcesList = IOPSCopyPowerSourcesList(powerSources)?.takeRetainedValue() as? [CFTypeRef] else {
            return
        }
        
        for source in sourcesList {
            guard let description = IOPSGetPowerSourceDescription(powerSources, source)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            
            // Check power source type
            if let powerSourceState = description[kIOPSPowerSourceStateKey as String] as? String {
                isOnBattery = (powerSourceState == kIOPSBatteryPowerValue as String)
            }
            
            // Get battery level
            if let currentCapacity = description[kIOPSCurrentCapacityKey as String] as? Int {
                batteryLevel = currentCapacity
            }
            
            // Get time remaining
            if let timeToEmpty = description[kIOPSTimeToEmptyKey as String] as? Int {
                timeRemaining = timeToEmpty > 0 ? timeToEmpty : nil
            }
        }
        
        // Notify if state changed
        if previousState != isOnBattery {
            print("Battery state changed: \(isOnBattery ? "On Battery" : "On AC Power")")
            onBatteryStateChange?(isOnBattery)
        }
    }
    
    func getBatteryInfo() -> (isOnBattery: Bool, level: Int, timeRemaining: Int?) {
        updateBatteryState()
        return (isOnBattery, batteryLevel, timeRemaining)
    }
}
