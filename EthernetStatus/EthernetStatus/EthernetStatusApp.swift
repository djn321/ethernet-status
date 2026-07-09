import SwiftUI

// This is the @main entry point.
// The app runs entirely from AppDelegate - no windows, no Dock icon.
// LSUIElement = YES in Info.plist suppresses the Dock icon and menu bar.

@main
struct EthernetStatusApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No windows. Settings is a required placeholder for the App protocol.
        // It is never accessible because LSUIElement = YES removes the menu bar.
        Settings { EmptyView() }
    }
}
