import SwiftUI

// Buttons answer the first click even though the folded timer never takes the keyboard.
final class Host<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class Panel: NSPanel {
    // Keep the keyboard in the app you're working in until the panel opens.
    var takesFocus = false
    override var canBecomeKey: Bool { takesFocus }
    override var canBecomeMain: Bool { false }

    init<V: View>(_ view: V, width: CGFloat, height: CGFloat) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: width, height: height),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isFloatingPanel = true
        level = .floating
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        appearance = NSAppearance(named: .darkAqua)
        let host = Host(rootView: view)
        host.sizingOptions = []
        contentView = host
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           let text = firstResponder as? NSTextView {
            switch event.charactersIgnoringModifiers {
            case "v": text.paste(nil)
            case "c": text.copy(nil)
            case "x": text.cut(nil)
            case "a": text.selectAll(nil)
            default: return super.performKeyEquivalent(with: event)
            }
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let m = Model()
    lazy var window = Panel(TimerView(m: m, player: m.spotify), width: TimerView.width(m), height: Placement.pillHeight)
    var pill = NSRect.zero // Where the window folds back to.
    var unfolded = false
    var animation = 0
    var animating = false
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    var dragStart: (NSPoint, NSPoint)?
    var dragging = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        status.button?.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "Silo")
        status.button?.toolTip = "Silo"
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        m.resize = { [weak self] in self?.layout() }
        m.tick()
        m.spotify.refresh()
        center()
        window.orderFrontRegardless()
        m.expand(!UserDefaults.standard.bool(forKey: "launched"))
        UserDefaults.standard.set(true, forKey: "launched")
        NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .keyDown]) { [weak self] event in
            guard let self else { return event }
            if event.type == .keyDown && event.keyCode == 53 {
                self.m.expand(false)
                return nil
            }
            return self.drag(event)
        }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.m.tick()
            self.status.button?.toolTip = String(format: "Silo · %@ %02d:%02d", self.m.label, self.m.seconds / 60, self.m.seconds % 60)
            if Int(self.m.now.timeIntervalSince1970) % 3 == 0 { self.m.spotify.refresh() }
            if self.pill.width != TimerView.width(self.m), !self.dragging, !self.animating { self.layout() }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    // Any press can become a drag, except on text fields and other native controls.
    func drag(_ event: NSEvent) -> NSEvent? {
        let point = NSEvent.mouseLocation
        switch event.type {
        case .leftMouseDown:
            dragStart = nil
            if event.window === window, !animating, !(window.contentView?.hitTest(event.locationInWindow) is NSControl),
               !(window.contentView?.hitTest(event.locationInWindow) is NSText) {
                dragStart = (point, window.frame.origin)
            }
        case .leftMouseDragged:
            guard let (start, origin) = dragStart else { break }
            let first = !dragging && hypot(point.x - start.x, point.y - start.y) >= 3
            if first { dragging = true }
            guard dragging else { break }
            window.setFrameOrigin(NSPoint(x: origin.x + point.x - start.x, y: origin.y + point.y - start.y))
            return first ? released(event) : nil
        case .leftMouseUp:
            dragStart = nil
            guard dragging else { break }
            dragging = false
            if let screen {
                pill = Placement.pill(Placement.clamp(window.frame, to: screen), width: TimerView.width(m), in: screen)
            }
            layout()
            return released(event)
        default: break
        }
        return event
    }

    // Moves the event off the window so the button under a drag lets go without firing.
    func released(_ event: NSEvent) -> NSEvent? {
        NSEvent.mouseEvent(with: event.type, location: NSPoint(x: -10_000, y: -10_000), modifierFlags: event.modifierFlags,
                           timestamp: event.timestamp, windowNumber: event.windowNumber, context: nil,
                           eventNumber: event.eventNumber, clickCount: event.clickCount, pressure: event.pressure)
    }

    var screen: NSRect? { (window.screen ?? NSScreen.main)?.visibleFrame }

    @objc func center() {
        guard let screen = NSScreen.main?.visibleFrame else { return }
        let width = TimerView.width(m)
        pill = NSRect(x: screen.midX - width / 2, y: screen.maxY - 6 - Placement.pillHeight, width: width, height: Placement.pillHeight)
        window.setFrameOrigin(pill.origin) // Moves to the main screen before layout reads it.
        layout()
    }

    func layout() {
        guard let screen else { return }
        pill = Placement.pill(pill, width: TimerView.width(m), in: screen)
        let target = m.expanded ? Placement.panel(from: pill, in: screen) : pill
        let toggled = unfolded != m.expanded
        unfolded = m.expanded
        if toggled {
            if unfolded {
                window.takesFocus = true
                if NSApp.currentEvent?.type == .leftMouseUp { window.makeKey() }
            }
            window.makeFirstResponder(nil)
        }
        animation += 1
        let id = animation
        animating = true
        let still = !toggled || !window.isVisible || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        NSAnimationContext.runAnimationGroup({
            $0.duration = still ? 0 : 0.3
            $0.timingFunction = CAMediaTimingFunction(controlPoints: 0.32, 0.72, 0, 1)
            if still { window.setFrame(target, display: true) } else { window.animator().setFrame(target, display: true) }
        }, completionHandler: { [weak self] in
            guard let self, id == self.animation else { return }
            self.animating = false
            self.window.invalidateShadow()
            if !self.unfolded { self.returnFocus() }
        })
    }

    // A panel can't hand the keyboard back while it stays on screen, so reorder it in place.
    func returnFocus() {
        window.takesFocus = false
        if window.isKeyWindow, window.isVisible {
            window.orderOut(nil)
            window.orderFrontRegardless()
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) { layout() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        window.orderFrontRegardless()
        m.expand(true)
        return true
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func item(_ name: String, _ action: Selector) {
            menu.addItem(withTitle: name, action: action, keyEquivalent: "").target = self
        }
        item("\(m.action) \(m.label.lowercased())", #selector(toggle))
        item(window.isVisible ? "Hide timer" : "Show timer", #selector(visibility))
        item("Center timer", #selector(recenter))
        item("Settings…", #selector(settings))
        menu.addItem(.separator())
        item("Quit Silo", #selector(quit))
    }

    @objc func toggle() { m.toggle() }
    @objc func visibility() {
        m.expand(false)
        if window.isVisible { window.orderOut(nil) } else { window.orderFrontRegardless() }
    }
    @objc func recenter() { center(); window.orderFrontRegardless() }
    @objc func settings() { window.orderFrontRegardless(); m.expand(true); m.settings = true }
    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = App()
app.delegate = delegate
app.run()
