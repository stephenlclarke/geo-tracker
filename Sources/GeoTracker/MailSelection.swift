import AppKit
import Carbon

/// MailKit has no inbox selection callback. Cache only Mail's local message ID.
@MainActor
final class MailSelection {
    static let preference = "followMailSelection"
    private enum State: Equatable {
        case idle, unavailable, selected(Int)
    }
    private var state = State.idle
    private var timer: Timer?

    func configure(enabled: Bool, poll: @escaping @MainActor () -> Void) {
        timer?.invalidate()
        timer = nil
        state = .idle
        guard enabled else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            MainActor.assumeIsolated { poll() }
        }
        timer?.tolerance = 0.15
    }

    enum Result: Equatable {
        case unchanged, empty, denied, unavailable
        case headers(String)
    }

    private func unavailable(_ automatic: Bool) -> Result {
        if automatic && state == .unavailable { return .unchanged }
        state = .unavailable
        return .unavailable
    }

    private let script = NSAppleScript(source: """
        on readselection(previousID, timeLimit)
            with timeout of timeLimit seconds
                tell application id "com.apple.mail"
                    set chosen to selection
                    if (count of chosen) is not 1 then return {"0", ""}
                    set selectedMessage to item 1 of chosen
                    set localID to (id of selectedMessage) as text
                    if localID is previousID then return {localID, ""}
                    return {localID, all headers of selectedMessage}
                end tell
            end timeout
        end readselection
        """)

    func read(automatic: Bool) -> Result {
        let previous: String
        if automatic, case .selected(let id) = state {
            previous = String(id)
        } else {
            previous = ""
        }
        let event = NSAppleEventDescriptor(eventClass: AEEventClass(kASAppleScriptSuite),
                                           eventID: AEEventID(kASSubroutineEvent), targetDescriptor: nil,
                                           returnID: AEReturnID(kAutoGenerateReturnID),
                                           transactionID: AETransactionID(kAnyTransactionID))
        event.setParam(NSAppleEventDescriptor(string: "readselection"), forKeyword: AEKeyword(keyASSubroutineName))
        let arguments = NSAppleEventDescriptor.list()
        arguments.insert(NSAppleEventDescriptor(string: previous), at: 1)
        arguments.insert(NSAppleEventDescriptor(int32: automatic ? 2 : 15), at: 2)
        event.setParam(arguments, forKeyword: AEKeyword(keyDirectObject))
        var error: NSDictionary?
        let reply = script?.executeAppleEvent(event, error: &error)
        if (error?[NSAppleScript.errorNumber] as? Int) == -1743 { return .denied }
        return update(id: reply?.atIndex(1)?.stringValue.flatMap(Int.init),
                      headers: reply?.atIndex(2)?.stringValue, automatic: automatic)
    }

    func update(id: Int?, headers: String?, automatic: Bool) -> Result {
        guard let id, let headers else { return unavailable(automatic) }
        if automatic && state == .selected(id) { return .unchanged }
        guard id == 0 || !headers.isEmpty else { return unavailable(automatic) }
        state = .selected(id)
        return id == 0 ? .empty : .headers(headers)
    }
}
