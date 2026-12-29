import UniformTypeIdentifiers
import AppKit
import RouteCore
import SwiftUI

@main
struct GeoTracker: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    var body: some Scene { Settings { SettingsView(onFollowChange: delegate.setFollowing) } }
}

@MainActor
final class Delegate: NSObject, NSApplicationDelegate, NSToolbarDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 780),
                                  styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    private let selection = MailSelection()
    private var pendingDrop: UUID?
    private var pendingFiles: [URL]?
    private let track = NSToolbarItem.Identifier("TrackIt")
    private let load = NSToolbarItem.Identifier("Open")

    func applicationDidFinishLaunching(_: Notification) {
        item.button?.title = "TrackIt"
        item.button?.target = self
        item.button?.action = #selector(statusClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        if let button = item.button {
            let target = MessageDrop(frame: button.bounds)
            target.configure(button: button) { [weak self] in self?.beginDrop() }
            button.addSubview(target)
        }
        window.title = "GeoTracker"
        window.isReleasedWhenClosed = false
        window.collectionBehavior.insert(.moveToActiveSpace)
        window.minSize = NSSize(width: 460, height: 550)
        window.center()
        let toolbar = NSToolbar(identifier: "Route")
        toolbar.delegate = self
        toolbar.allowsUserCustomization = true
        toolbar.autosavesConfiguration = true
        toolbar.displayMode = .iconAndLabel
        window.toolbar = toolbar
        setFollowing(UserDefaults.standard.bool(forKey: MailSelection.preference))
        if let urls = pendingFiles {
            pendingFiles = nil
            readMessage(urls.count == 1 ? urls.first : nil)
        } else if CommandLine.arguments.contains("--demo") {
            show(MessageHeaders(["From": ["Alice <alice@example.org>"], "To": ["Sam <sam@example.net>"],
                                 "Subject": ["Sample delivery"], "Date": ["Tue, 29 Dec 2026 12:04:00 +0000"],
                                 "Received": ["from relay.example ([8.8.8.8]) by inbox.example; 12:05 UTC",
                  "from smtp.example ([1.0.0.1]) by relay.example; 12:04 UTC"]]), title: "Sample route")
        } else {
            show(nil, empty: "Select one message in Apple Mail, then click TrackIt in the menu bar. Or drop a message here or onto TrackIt in the menu bar.\n\nFor replies and forwards, enable TrackIt in Mail Settings under Extensions.")
        }
    }

    func applicationDidBecomeActive(_: Notification) {
        guard window.toolbar != nil, window.attachedSheet == nil,
              NSApp.keyWindow == nil || NSApp.keyWindow === window else { return }
        window.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        present()
        return true
    }

    private func present() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func show(_ message: MessageHeaders?, empty: String = "No Received headers were found.", title: String = "GeoTracker", activate: Bool = true) {
        pendingDrop = nil
        window.title = title
        let frame = window.frame
        let host = NSHostingView(rootView: MessageView(message: message, empty: empty))
        host.sizingOptions = []
        let target = MessageDrop(frame: window.contentLayoutRect)
        target.configure { [weak self] in self?.beginDrop() }
        host.frame = target.bounds
        host.autoresizingMask = [.width, .height]
        target.addSubview(host)
        window.contentView = target
        window.setFrame(frame, display: true)
        if activate { present() }
    }

    @objc private func statusClicked() {
        guard NSApp.currentEvent?.type == .rightMouseUp, let button = item.button else {
            trace()
            return
        }
        let menu = NSMenu()
        menu.addItem(withTitle: "Open GeoTracker", action: #selector(reveal), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit GeoTracker", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
    }

    @objc private func reveal() { present() }

    func setFollowing(_ enabled: Bool) {
        if !enabled && window.title == "Following Mail" { window.title = "GeoTracker" }
        selection.configure(enabled: enabled) { [weak self] in
            guard let self, self.window.occlusionState.contains(.visible),
                  self.window.attachedSheet == nil, self.pendingDrop == nil,
                  NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.mail"
            else { return }
            self.updateSelection(automatic: true)
        }
    }

    @objc private func trace() { updateSelection(automatic: false) }

    private func updateSelection(automatic: Bool) {
        switch selection.read(automatic: automatic) {
        case .unchanged: return
        case .headers(let text):
            show(MessageHeaders(text: text), title: automatic ? "Following Mail" : "GeoTracker", activate: !automatic)
        case .empty:
            show(nil, empty: automatic ? "Select one message in Apple Mail." :
                 "Select exactly one message in Apple Mail, then click TrackIt.", activate: !automatic)
        case .denied:
            if automatic {
                UserDefaults.standard.set(false, forKey: MailSelection.preference)
                setFollowing(false)
            }
            show(nil, empty: "Allow GeoTracker to control Mail in System Settings > Privacy & Security > Automation.",
                 activate: !automatic)
        case .unavailable:
            show(nil, empty: "Mail could not return the headers. Open the message and try again, or open an .eml file.",
                 activate: !automatic)
        }
    }

    @objc private func openFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "eml") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        readMessage(url)
    }

    func application(_: NSApplication, open urls: [URL]) {
        if window.toolbar == nil {
            pendingFiles = urls
        } else {
            readMessage(urls.count == 1 ? urls.first : nil)
        }
    }

    // All three drop targets share one request. Mail may finish exports out of order.
    private func beginDrop() -> MessageDrop.Receiver {
        let id = UUID()
        pendingDrop = id
        return { [weak self] url in
            guard let self, self.pendingDrop == id else { return }
            self.readMessage(url)
        }
    }

    private func readMessage(_ url: URL?) {
        guard let url else {
            show(nil, empty: "Drop one email at a time. If Mail cannot export it, save it as an .eml file.")
            return
        }
        do {
            show(try MessageFile.headers(at: url), title: "Email route")
        } catch {
            show(nil, empty: "Unable to read this email. Choose a single .eml file.")
        }
    }

    func toolbarAllowedItemIdentifiers(_: NSToolbar) -> [NSToolbarItem.Identifier] {
        [load, .flexibleSpace, track]
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarAllowedItemIdentifiers(toolbar)
    }

    func toolbar(_: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar _: Bool) -> NSToolbarItem? {
        let button = NSToolbarItem(itemIdentifier: id)
        button.label = id == track ? "TrackIt" : "Open .eml"
        button.image = NSImage(systemSymbolName: id == track ? "mappin.and.ellipse" : "folder", accessibilityDescription: button.label)
        button.target = self
        button.action = id == track ? #selector(trace) : #selector(openFile)
        if id == track, let image = button.image {
            let control = NSButton(image: image, target: self, action: #selector(trace))
            control.bezelStyle = .texturedRounded
            control.toolTip = "Drop one email here or click to trace the Mail selection"
            control.sizeToFit()
            let target = MessageDrop(frame: control.bounds)
            target.configure(button: control) { [weak self] in self?.beginDrop() }
            control.addSubview(target)
            button.view = control
        }
        return button
    }
}
