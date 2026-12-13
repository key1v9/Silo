import SwiftUI

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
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
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        appearance = NSAppearance(named: .darkAqua)
        let host = NSHostingView(rootView: view)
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
    lazy var pill = Panel(Pill(m: m, player: m.spotify), width: 184, height: 34)
    lazy var detail = Panel(Detail(m: m, player: m.spotify), width: 352, height: 354)
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    var outside: Any?
    var dragStart: (NSPoint, NSPoint)?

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
        pill.orderFrontRegardless()
        m.expand(!UserDefaults.standard.bool(forKey: "launched"))
        UserDefaults.standard.set(true, forKey: "launched")
        NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .keyDown]) { [weak self] event in
            guard let self else { return event }
            if event.type == .keyDown && event.keyCode == 53 {
                self.m.expand(false)
                return nil
            }
            if event.type == .leftMouseDown, event.window === self.pill, event.locationInWindow.x < 120 {
                self.dragStart = (NSEvent.mouseLocation, self.pill.frame.origin)
                return nil
            } else if event.type == .leftMouseDragged, let (start, origin) = self.dragStart {
                let point = NSEvent.mouseLocation
                self.pill.setFrameOrigin(NSPoint(x: origin.x + point.x - start.x, y: origin.y + point.y - start.y))
                self.positionDetail()
                return nil
            } else if event.type == .leftMouseUp, let (start, _) = self.dragStart {
                self.dragStart = nil
                let point = NSEvent.mouseLocation
                if hypot(point.x - start.x, point.y - start.y) < 3 {
                    self.m.expand(!self.m.expanded)
                } else {
                    self.layout()
                }
                return nil
            }
            return event
        }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.m.tick()
            self.status.button?.toolTip = String(format: "Silo · %@ %02d:%02d", self.m.label, self.m.seconds / 60, self.m.seconds % 60)
            if Int(self.m.now.timeIntervalSince1970) % 3 == 0 { self.m.spotify.refresh() }
            if self.pill.frame.width != self.width { self.layout() }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    var width: CGFloat { m.spotify.connected ? 213 : 184 }

    @objc func center() {
        guard let screen = NSScreen.main?.visibleFrame else { return }
        pill.setFrameOrigin(NSPoint(x: screen.midX - pill.frame.width / 2, y: screen.maxY - 44))
        layout()
    }

    func positionDetail() {
        guard let screen = (pill.screen ?? NSScreen.main)?.visibleFrame else { return }
        let x = max(screen.minX + 6, min(pill.frame.midX - 176, screen.maxX - 358))
        let below = pill.frame.minY - detail.frame.height - 8
        detail.setFrameOrigin(NSPoint(x: x, y: below < screen.minY ? pill.frame.maxY + 8 : below))
    }

    func layout() {
        guard let screen = (pill.screen ?? NSScreen.main)?.visibleFrame else { return }
        let x = max(screen.minX, min(screen.maxX - width, pill.frame.midX - width / 2))
        let y = max(screen.minY, min(screen.maxY - 34, pill.frame.minY))
        pill.setFrame(NSRect(x: x, y: y, width: width, height: 34), display: true)
        positionDetail()
        if m.expanded {
            if !detail.isVisible {
                detail.alphaValue = 0
                detail.orderFrontRegardless()
                NSAnimationContext.runAnimationGroup {
                    $0.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.15
                    detail.animator().alphaValue = 1
                }
            }
            if outside == nil {
                outside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                    self?.m.expand(false)
                }
            }
        } else {
            detail.orderOut(nil)
            if let outside { NSEvent.removeMonitor(outside); self.outside = nil }
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) { layout() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        pill.orderFrontRegardless()
        m.expand(true)
        return true
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func item(_ name: String, _ action: Selector) {
            menu.addItem(withTitle: name, action: action, keyEquivalent: "").target = self
        }
        item("\(m.action) \(m.label.lowercased())", #selector(toggle))
        item(pill.isVisible ? "Hide timer" : "Show timer", #selector(visibility))
        item("Center timer", #selector(recenter))
        item("Settings…", #selector(settings))
        menu.addItem(.separator())
        item("Quit Silo", #selector(quit))
    }

    @objc func toggle() { m.toggle() }
    @objc func visibility() {
        m.expand(false)
        if pill.isVisible { pill.orderOut(nil) } else { pill.orderFrontRegardless() }
    }
    @objc func recenter() { center(); pill.orderFrontRegardless() }
    @objc func settings() { pill.orderFrontRegardless(); m.expand(true); m.settings = true }
    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = App()
app.delegate = delegate
app.run()
