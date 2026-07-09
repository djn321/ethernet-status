# Ethernet Status

A macOS menu bar app that shows the status of your ethernet connection at a glance.

## Features

- **Three connection states** shown via menu bar icon:
  - Active - ethernet is your primary route
  - Inactive - cable connected but another interface (e.g. Wi-Fi) is routing
  - Disconnected - no ethernet interface detected
- **Live connection details** on click:
  - Interface name and negotiated link speed (e.g. 1 Gbps)
  - IPv4 and IPv6 local addresses
  - MAC address
  - Live upload and download throughput (updated every second)

## Requirements

- macOS 12 (Monterey) or later
- Xcode 14 or later (to build from source)

## Building

1. Open `EthernetStatus.xcodeproj` in Xcode
2. Select the EthernetStatus target
3. Press ⌘R to build and run

The app runs as a menu bar agent (no Dock icon).
