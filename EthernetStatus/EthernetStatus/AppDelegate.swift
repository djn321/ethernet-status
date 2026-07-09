import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem?
    private let monitor = EthernetMonitor()

    // MARK: - App lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide the app from the Dock - menu bar only
        NSApp.setActivationPolicy(.accessory)

        setupStatusItem()

        monitor.onUpdate = { [weak self] in
            self?.refresh()
        }
        monitor.start()

        // Initial render before the first monitor callback arrives
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor.stop()
    }

    // MARK: - Status item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem?.button else { return }
        button.image = symbolImage("cable.connector")
        button.image?.isTemplate = true
        button.imageScaling = .scaleProportionallyDown
    }

    // MARK: - Refresh

    private func refresh() {
        updateIcon()
        updateMenu()
    }

    private func updateIcon() {
        guard let button = statusItem?.button else { return }

        switch monitor.status {
        case .active:
            // Full opacity template image - adapts to light/dark menu bar automatically
            button.image = symbolImage("cable.connector")
            button.image?.isTemplate = true
            button.alphaValue = 1.0

        case .inactive:
            // Dimmed - cable is connected but traffic is going via another interface
            button.image = symbolImage("cable.connector")
            button.image?.isTemplate = true
            button.alphaValue = 0.4

        case .disconnected:
            // Red tinted - clearly indicates no connection
            let config = NSImage.SymbolConfiguration(paletteColors: [.systemRed])
            button.image = NSImage(systemSymbolName: "cable.connector", accessibilityDescription: nil)?
                .withSymbolConfiguration(config)
            button.image?.isTemplate = false
            button.alphaValue = 1.0
        }
    }

    private func updateMenu() {
        statusItem?.menu = MenuBuilder.build(
            status:     monitor.status,
            interfaces: monitor.interfaces,
            throughput: monitor.throughput,
            quitTarget: self,
            quitAction: #selector(quit)
        )
    }

    // MARK: - Actions

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // MARK: - Helpers

    private func symbolImage(_ name: String) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)
    }
}
