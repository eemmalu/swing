import AppKit
import SwiftUI

/// A menu-style box below the menu bar icon.
final class MenuBarPanel: NSPanel {
    private static let cornerRadius: CGFloat = 14
    private let hosting: NSView
    private var monitors: [Any] = []

    init(content: some View) {
        hosting = NSHostingView(rootView: content)
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]

        appearance = NSAppearance(named: .aqua)

        let background = NSView()
        background.wantsLayer = true
        background.layer?.cornerRadius = Self.cornerRadius
        background.layer?.masksToBounds = true
        background.layer?.borderWidth = 1
        background.layer?.borderColor = NSColor(hex: "#E4DBCA").cgColor

        hosting.frame = background.bounds
        hosting.autoresizingMask = [.width, .height]
        background.addSubview(hosting)
        contentView = background
    }

    /// Lets the panel take keyboard input.
    override var canBecomeKey: Bool { true }

    /// Closes the panel on Esc.
    override func cancelOperation(_ sender: Any?) {
        close()
    }

    override func close() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        NSWorkspace.shared.notificationCenter.removeObserver(self, name: NSWorkspace.didActivateApplicationNotification, object: nil)
        super.close()
    }

    /// Shows the panel below the given icon
    func show(below icon: NSRect, on screen: NSScreen?, itemWindow: NSWindow) {
        setContentSize(hosting.fittingSize)
        var origin = NSPoint(x: icon.minX, y: icon.minY - frame.height)
        if let visible = screen?.visibleFrame {
            let edgeMargin: CGFloat = 5
            origin.x = min(origin.x, visible.maxX - frame.width - edgeMargin)
        }
        setFrameOrigin(origin)
        makeKeyAndOrderFront(nil)
        makeFirstResponder(nil)
        invalidateShadow()
        closeOnClickOutside(except: itemWindow)
    }

    /// Resizes the panel to fit its content, keeping the top edge in place
    func fitContent() {
        let top = frame.maxY
        setContentSize(hosting.fittingSize)
        setFrameOrigin(NSPoint(x: frame.minX, y: top - frame.height))
        invalidateShadow()
    }

    /// Closes the panel on a click anywhere else or a switch to another app.
    private func closeOnClickOutside(except itemWindow: NSWindow) {
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: clicks, handler: { [weak self] _ in
            self?.close()
        }) {
            monitors.append(monitor)
        }
        if let monitor = NSEvent.addLocalMonitorForEvents(matching: clicks, handler: { [weak self] event in
            if let self, event.window !== self, event.window !== itemWindow {
                self.close()
            }
            return event
        }) {
            monitors.append(monitor)
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appActivated),
            name: NSWorkspace.didActivateApplicationNotification, object: nil
        )
    }

    @objc private func appActivated(_ notification: Notification) {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if app != .current { close() }
    }
}
