# Ethernet Status

A macOS menu bar app that shows ethernet connection status, negotiated link speed, IP/MAC addresses, and live upload/download throughput at a glance.

## Structure

The git repo root (`Ethernet Status/`) contains one extra nesting level before the actual Xcode project:

- `EthernetStatus/README.md` - user-facing feature description (note: not at repo root).
- `EthernetStatus/EthernetStatus.xcodeproj` - Xcode project.
- `EthernetStatus/EthernetStatus/` - Swift sources: `EthernetStatusApp.swift`, `AppDelegate.swift`, `EthernetMonitor.swift`, `InterfaceInfo.swift`, `MenuBuilder.swift`.

## GitHub

- Repo: https://github.com/djn321/ethernet-status (private)
- Not deployed - native macOS menu bar app, run locally via Xcode. No App Store distribution.

## Documentation

Project folder: `Software Projects/Ethernet Status` in Nick's Obsidian vault.

## Web Services / External Accounts

None. No network calls beyond reading local interface state.

## Notes

Menu bar apps of this kind don't archive/submit the same way as the watchOS apps in this dev folder - see `~/Library/Mobile Documents/iCloud~md~obsidian/Documents/Notes/llm_context/ios.md` only if distribution beyond local builds is ever considered.
