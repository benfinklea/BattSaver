# BattSaver

A native macOS menu bar app that monitors battery usage and helps you close power-hungry applications to extend battery life.

## Features

- **Battery Monitoring**: Detects when you're on battery power vs AC
- **Power Hog Detection**: Identifies apps using excessive CPU
- **Smart Alerts**: Prompts you to quit power-hungry apps
- **Graceful Termination**: Politely asks apps to quit (no force-kill)
- **Configurable**: Adjust check intervals and CPU thresholds
- **Menu Bar UI**: Minimal footprint, always accessible

## Requirements

- macOS 13.0 (Ventura) or later
- Apple Silicon or Intel Mac

## Building

### Option 1: Swift Package Manager (Command Line)

```bash
cd BattSaver
swift build -c release
```

The binary will be at `.build/release/BattSaver`

### Option 2: Xcode

1. Open `Package.swift` in Xcode
2. Select your Mac as the destination
3. Build (⌘B) and Run (⌘R)

### Creating an App Bundle

For distribution, you'll want an app bundle. Create `BattSaver.app`:

```bash
# Build release binary
swift build -c release

# Create app bundle structure
mkdir -p BattSaver.app/Contents/MacOS
mkdir -p BattSaver.app/Contents/Resources

# Copy binary
cp .build/release/BattSaver BattSaver.app/Contents/MacOS/

# Create Info.plist
cat > BattSaver.app/Contents/Info.plist << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>BattSaver</string>
    <key>CFBundleIdentifier</key>
    <string>com.benfinklea.battsaver</string>
    <key>CFBundleName</key>
    <string>BattSaver</string>
    <key>CFBundleDisplayName</key>
    <string>BattSaver</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>BattSaver needs permission to quit apps on your behalf.</string>
</dict>
</plist>
PLIST
```

## Notarization (For Distribution)

To distribute outside the App Store:

1. Code sign with Developer ID:
```bash
codesign --deep --force --options runtime --sign "Developer ID Application: Your Name" BattSaver.app
```

2. Create a ZIP for notarization:
```bash
ditto -c -k --keepParent BattSaver.app BattSaver.zip
```

3. Submit for notarization:
```bash
xcrun notarytool submit BattSaver.zip --apple-id YOUR_APPLE_ID --team-id YOUR_TEAM_ID --password YOUR_APP_SPECIFIC_PASSWORD --wait
```

4. Staple the ticket:
```bash
xcrun stapler staple BattSaver.app
```

## Usage

1. Launch BattSaver - it appears in your menu bar
2. When on battery power, it monitors CPU usage every 5 minutes (configurable)
3. If an app exceeds 25% CPU (configurable), you'll be prompted to quit it
4. Click the menu bar icon to see:
   - Current battery status
   - Top power-using apps
   - Quick access to preferences

## Preferences

- **Check Interval**: How often to scan (1-15 minutes)
- **CPU Threshold**: When to trigger alerts (10-50%)
- **Launch at Login**: Start automatically
- **Ignored Apps**: Apps to never alert about

## Privacy & Security

BattSaver:
- Does NOT send any data to external servers
- Does NOT require network access
- Only monitors app names and CPU usage
- Requires Accessibility permission to terminate apps (optional)

## License

MIT License - See LICENSE file

## Author

Ben Finklea
