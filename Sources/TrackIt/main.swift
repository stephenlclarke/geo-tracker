import MailKit
import RouteCore
import SwiftUI

@objc(TrackItExtension)
final class TrackItExtension: NSObject, MEExtension {
    func handler(for _: MEComposeSession) -> MEComposeSessionHandler { ComposeHandler() }
}

final class ComposeHandler: NSObject, MEComposeSessionHandler {
    func mailComposeSessionDidBegin(_: MEComposeSession) {
        // Read headers only when the user clicks TrackIt.
    }
    func mailComposeSessionDidEnd(_: MEComposeSession) {
        // The handler retains no message or session state to release.
    }

    func viewController(for session: MEComposeSession) -> MEExtensionViewController {
        let original = session.composeContext.originalMessage
        var fields = original?.headers?.first { $0.key.lowercased() == "received" }?.value ?? []
        if fields.isEmpty, let data = original?.rawData {
            fields = Route.received(in: String(decoding: data.prefix(512 * 1024), as: UTF8.self))
        }
        let controller = RouteController()
        controller.fields = fields
        controller.isNew = original == nil
        return controller
    }
}

final class RouteController: MEExtensionViewController {
    var fields: [String] = []
    var isNew = false

    override func loadView() {
        let content = RouteView(fields: fields, empty: isNew
            ? "Reply to or forward a message to see its route."
            : "Mail supplied no Received headers. Try TrackIt in the Mac menu bar.")
        preferredContentSize = NSSize(width: 480, height: 510)
        view = NSHostingView(rootView: content.frame(width: 480, height: 510))
    }
}
