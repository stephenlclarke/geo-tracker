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
        let message = original.map { email in
            var fields = email.headers ?? [:]
            let names = Set(fields.keys.map { $0.lowercased() })
            if !names.contains("from") { fields["From"] = [email.fromAddress.rawString] }
            if !names.contains("to") { fields["To"] = email.toAddresses.map(\.rawString) }
            if !names.contains("subject") { fields["Subject"] = [email.subject] }
            if !names.isSuperset(of: ["date", "received"]), let data = email.rawData {
                let text = String(decoding: data.prefix(512 * 1024), as: UTF8.self)
                let raw = MessageHeaders(text: text)
                if !names.contains("date") { fields["Date"] = [raw.sent] }
                if !names.contains("received") { fields["Received"] = raw.received }
            }
            return MessageHeaders(fields)
        }
        let controller = RouteController()
        controller.message = message
        controller.isNew = original == nil
        return controller
    }
}

final class RouteController: MEExtensionViewController {
    var message: MessageHeaders?
    var isNew = false

    override func loadView() {
        let content = RouteView(message: message, empty: isNew
            ? "Reply to or forward a message to see its route."
            : "Mail supplied no Received headers. Try TrackIt in the Mac menu bar.")
        preferredContentSize = NSSize(width: 480, height: 590)
        view = NSHostingView(rootView: content.frame(width: 480, height: 590))
    }
}
