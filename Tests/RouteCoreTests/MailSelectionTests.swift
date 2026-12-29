import Testing
@testable import GeoTracker

@MainActor @Test func followChangesAndManualRefresh() {
    let reader = MailSelection()
    #expect(reader.update(id: 21, headers: "A", automatic: true) == .headers("A"))
    #expect(reader.update(id: 21, headers: "", automatic: true) == .unchanged)
    #expect(reader.update(id: 22, headers: "B", automatic: true) == .headers("B"))
    #expect(reader.update(id: 22, headers: "B", automatic: false) == .headers("B"))
    #expect(reader.update(id: 0, headers: "", automatic: true) == .empty)
    #expect(reader.update(id: 0, headers: "", automatic: true) == .unchanged)
    #expect(reader.update(id: 22, headers: "B", automatic: true) == .headers("B"))
    reader.configure(enabled: false) {}
    #expect(reader.update(id: 22, headers: "B", automatic: true) == .headers("B"))
}

@MainActor @Test func retryWhenMailIsUnavailable() {
    let reader = MailSelection()
    #expect(reader.update(id: 21, headers: "A", automatic: true) == .headers("A"))
    #expect(reader.update(id: nil, headers: nil, automatic: true) == .unavailable)
    #expect(reader.update(id: 22, headers: "", automatic: true) == .unchanged)
    #expect(reader.update(id: 22, headers: "B", automatic: true) == .headers("B"))
}
