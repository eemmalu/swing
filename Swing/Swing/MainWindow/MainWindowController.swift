import AppKit
import SwiftData
import SwiftUI

/// The main window. The app shows a Dock icon only while it's open.
final class MainWindowController: NSObject, NSWindowDelegate {
    private let container: ModelContainer

    init(container: ModelContainer) {
        self.container = container
    }

    private lazy var window: NSWindow = {
        let rootView = MainWindowView().modelContainer(container)
        let window = NSWindow(contentViewController: NSHostingController(rootView: rootView))
        window.title = "Swing"
        window.setContentSize(NSSize(width: 480, height: 560))
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }()

    func show() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
