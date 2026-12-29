import AppKit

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

    func read(automatic: Bool) -> Result {
        // Only integers from the previous response enter the script, never header text.
        let previous: String
        if automatic, case .selected(let id) = state {
            previous = String(id)
        } else {
            previous = ""
        }
        let script = NSAppleScript(source: """
            with timeout of \(automatic ? 2 : 15) seconds
                tell application id "com.apple.mail"
                    set chosen to selection
                    if (count of chosen) is not 1 then return {"0", ""}
                    set selectedMessage to item 1 of chosen
                    set localID to (id of selectedMessage) as text
                    if localID is "\(previous)" then return {localID, ""}
                    return {localID, all headers of selectedMessage}
                end tell
            end timeout
            """)
        var error: NSDictionary?
        let reply = script?.executeAndReturnError(&error)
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
