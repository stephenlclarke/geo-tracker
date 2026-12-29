import AppKit
import UniformTypeIdentifiers

/// A normal container for the route view, or a transparent layer on the status button.
@MainActor
final class MessageDrop: NSView {
    typealias Receiver = @MainActor (URL?) -> Void
    private var begin: (() -> Receiver?)?
    private weak var button: NSButton?

    func configure(button: NSButton? = nil, begin: @escaping () -> Receiver?) {
        self.button = button
        self.begin = begin
        autoresizingMask = [.width, .height]
        let promises = NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) }
        registerForDraggedTypes(promises + [.fileURL])
        wantsLayer = true
    }

    override func mouseDown(with event: NSEvent) {
        if let button { button.mouseDown(with: event) } else { super.mouseDown(with: event) }
    }

    override func rightMouseDown(with event: NSEvent) {
        if let button { button.rightMouseDown(with: event) } else { super.rightMouseDown(with: event) }
    }

    private enum Input {
        case file(URL)
        case promise(NSFilePromiseReceiver)
    }

    private func input(_ board: NSPasteboard) -> Input? {
        guard board.pasteboardItems?.count == 1 else { return nil }
        if let urls = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           let url = urls.first, urls.count == 1, url.pathExtension.lowercased() == "eml" {
            return .file(url)
        }
        guard let promises = board.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver],
              promises.count == 1, let promise = promises.first, promise.fileTypes.count == 1,
              let type = promise.fileTypes.first,
              UTType(type)?.conforms(to: .emailMessage) == true || type == "com.apple.mail.email"
        else { return nil }
        return .promise(promise)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard sender.draggingSourceOperationMask.contains(.copy), input(sender.draggingPasteboard) != nil else {
            return []
        }
        layer?.borderColor = NSColor.controlAccentColor.cgColor
        layer?.borderWidth = 3
        return .copy
    }

    override func draggingExited(_: NSDraggingInfo?) { layer?.borderWidth = 0 }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        layer?.borderWidth = 0
        guard let drop = input(sender.draggingPasteboard), let receive = begin?() else { return false }
        switch drop {
        case .file(let url): receive(url)
        case .promise(let promise): fulfil(promise, receive: receive)
        }
        return true
    }

    private func fulfil(_ promise: NSFilePromiseReceiver, receive: @escaping @MainActor (URL?) -> Void) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false,
                                                    attributes: [.posixPermissions: 0o700])
        } catch {
            receive(nil)
            return
        }
        // Mail writes its copy asynchronously. Finish reading before releasing file coordination.
        promise.receivePromisedFiles(atDestination: folder, options: [:], operationQueue: .main) { url, error in
            defer { try? FileManager.default.removeItem(at: folder) }
            let local = url.resolvingSymlinksInPath().deletingLastPathComponent().path == folder.resolvingSymlinksInPath().path
            let accepted = error == nil && local && promise.fileNames.count <= 1
            MainActor.assumeIsolated { receive(accepted ? url : nil) }
        }
    }
}
