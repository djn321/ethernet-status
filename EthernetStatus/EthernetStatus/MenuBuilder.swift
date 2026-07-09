import AppKit

class MenuBuilder {

    static func build(
        status:     ConnectionStatus,
        interfaces: [InterfaceInfo],
        throughput: ThroughputInfo,
        quitTarget: AnyObject,
        quitAction: Selector
    ) -> NSMenu {
        let menu = NSMenu()

        // ── Status line ──────────────────────────────────────────────
        menu.addItem(headerItem(statusTitle(for: status)))
        menu.addItem(.separator())

        if interfaces.isEmpty {
            menu.addItem(infoItem("No ethernet interface detected"))
        } else {
            for iface in interfaces {
                // Interface name and negotiated speed
                menu.addItem(infoItem(col("Interface:", iface.name)))
                menu.addItem(infoItem(col("Speed:",     iface.linkSpeedDescription)))

                if let ip4 = iface.ipv4 {
                    menu.addItem(infoItem(col("IPv4:", ip4)))
                }
                if let ip6 = iface.ipv6 {
                    menu.addItem(infoItem(col("IPv6:", ip6)))
                }
                if let mac = iface.mac {
                    menu.addItem(infoItem(col("MAC:", mac)))
                }

                // Separator between multiple interfaces
                if iface.name != interfaces.last?.name {
                    menu.addItem(.separator())
                }
            }

            // ── Throughput ───────────────────────────────────────────
            menu.addItem(.separator())
            menu.addItem(infoItem("↑  " + throughput.uploadFormatted))
            menu.addItem(infoItem("↓  " + throughput.downloadFormatted))
        }

        // ── Quit ─────────────────────────────────────────────────────
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Quit Ethernet Status", action: quitAction, keyEquivalent: "q")
        quitItem.target = quitTarget
        menu.addItem(quitItem)

        return menu
    }

    // MARK: - Helpers

    private static func statusTitle(for status: ConnectionStatus) -> String {
        switch status {
        case .active:       return "Ethernet: Active"
        case .inactive:     return "Ethernet: Inactive (not primary)"
        case .disconnected: return "Ethernet: Disconnected"
        }
    }

    /// Pads the label to a fixed width so values align in a monospaced menu.
    private static func col(_ label: String, _ value: String) -> String {
        let width = 12
        let padded = label.padding(toLength: width, withPad: " ", startingAt: 0)
        return padded + value
    }

    /// Non-selectable info row rendered in a small monospaced font.
    private static func infoItem(_ text: String) -> NSMenuItem {
        let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        item.isEnabled = false
        item.attributedTitle = NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.monospacedSystemFont(
                    ofSize: NSFont.smallSystemFontSize,
                    weight: .regular
                )
            ]
        )
        return item
    }

    /// Bold header row (status line).
    private static func headerItem(_ text: String) -> NSMenuItem {
        let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        item.isEnabled = false
        item.attributedTitle = NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
            ]
        )
        return item
    }
}
