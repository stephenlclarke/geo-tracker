import Foundation

public enum MessageFile {
    public static func headers(at url: URL) throws -> MessageHeaders {
        guard url.isFileURL, url.pathExtension.lowercased() == "eml",
              try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: 512 * 1024) ?? Data()
        return MessageHeaders(text: String(decoding: data, as: UTF8.self))
    }
}
