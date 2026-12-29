import UniformTypeIdentifiers
import AppKit
import RouteCore
import SwiftUI

@main
struct GeoTracker: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    var body: some Scene { Settings { EmptyView() } }
}

@MainActor
final class Delegate: NSObject, NSApplicationDelegate, NSToolbarDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 710),
                                  styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    private let track = NSToolbarItem.Identifier("TrackIt")
    private let load = NSToolbarItem.Identifier("Open")

    func applicationDidFinishLaunching(_: Notification) {
        item.button?.title = "TrackIt"
        item.button?.target = self
        item.button?.action = #selector(statusClicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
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
        if CommandLine.arguments.contains("--demo") {
            show(["from relay.example ([8.8.8.8]) by inbox.example; 12:05 UTC",
                  "from smtp.example ([1.0.0.1]) by relay.example; 12:04 UTC"], title: "Sample route")
        } else {
            show([], empty: "Select one message in Apple Mail, then click TrackIt in the menu bar. Or open an .eml file.\n\nFor replies and forwards, enable TrackIt in Mail Settings under Extensions.")
        }
    }

    func applicationDidBecomeActive(_: Notification) {
        guard window.toolbar != nil, window.attachedSheet == nil else { return }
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

    private func show(_ fields: [String], empty: String = "No Received headers were found.", title: String = "GeoTracker") {
        window.title = title
        let frame = window.frame
        let host = NSHostingView(rootView: RouteView(fields: fields, empty: empty))
        host.sizingOptions = []
        window.contentView = host
        window.setFrame(frame, display: true)
        present()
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

    @objc private func trace() {
        let script = NSAppleScript(source: """
            with timeout of 15 seconds
                tell application id "com.apple.mail"
                    set chosen to selection
                    if (count of chosen) is not 1 then return ""
                    return all headers of item 1 of chosen
                end tell
            end timeout
            """)
        var error: NSDictionary?
        let response = script?.executeAndReturnError(&error)
        if let error {
            show([], empty: (error[NSAppleScript.errorNumber] as? Int) == -1743
                 ? "Allow GeoTracker to control Mail in System Settings > Privacy & Security > Automation."
                 : "Mail could not return the headers. Open the message and try again, or open an .eml file.")
        } else if let headers = response?.stringValue, !headers.isEmpty {
            show(Route.received(in: headers))
        } else {
            show([], empty: "Select exactly one message in Apple Mail, then click TrackIt.")
        }
    }

    @objc private func openFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "eml") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: 512 * 1024) ?? Data()
            show(Route.received(in: String(decoding: data, as: UTF8.self)), title: "Saved message")
        } catch {
            show([], empty: "Unable to read the selected file.")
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
        return button
    }
}
