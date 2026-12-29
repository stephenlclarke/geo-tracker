import Foundation

public struct MessageHeaders {
    public let received: [String]
    public let from: String
    public let to: String
    public let subject: String
    public let sent: String

    public init(_ fields: [String: [String]]) {
        func values(_ key: String) -> [String] {
            fields.first { $0.key.lowercased() == key }?.value ?? []
        }
        received = values("received")
        from = Self.decode(values("from").joined(separator: ", "))
        to = Self.decode(values("to").joined(separator: ", "))
        subject = Self.decode(values("subject").first ?? "")
        sent = values("date").first ?? ""
    }

    public init(text: String) {
        var fields: [String: [String]] = [:]
        var key: String?
        for line in text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: .newlines) {
            if line.isEmpty { break }
            if line.first == " " || line.first == "\t" {
                if let key, let index = fields[key]?.indices.last {
                    fields[key]?[index] += " " + line.trimmingCharacters(in: .whitespaces)
                }
                continue
            }
            key = nil
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = line[..<colon].lowercased()
            guard ["received", "from", "to", "subject", "date"].contains(name) else { continue }
            key = name
            fields[name, default: []].append(line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces))
        }
        self.init(fields)
    }

    // RFC 2047 permits folded, adjacent encoded words in subjects and address names.
    private static func decode(_ text: String) -> String {
        let word = #/=\?([^?\s]+)\?([bBqQ])\?([^?\s]+)\?=/#
        var result = ""
        var start = text.startIndex
        var decodedPrevious = false
        for match in text.matches(of: word) {
            let gap = text[start..<match.range.lowerBound]
            let (_, charset, method, encoded) = match.output
            let value = decodeWord(charset, method, encoded)
            if !decodedPrevious || value == nil || !gap.allSatisfy(\.isWhitespace) { result += gap }
            result += value ?? String(match.0)
            decodedPrevious = value != nil
            start = match.range.upperBound
        }
        return result + text[start...]
    }

    private static func decodeWord(_ charset: Substring, _ method: Substring, _ encoded: Substring) -> String? {
        let code = CFStringConvertIANACharSetNameToEncoding(String(charset) as CFString)
        guard code != kCFStringEncodingInvalidId else { return nil }
        let encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(code))
        let data = method.lowercased() == "b" ? Data(base64Encoded: String(encoded)) : quotedBytes(encoded)
        return data.flatMap { String(data: $0, encoding: encoding) }
    }

    private static func quotedBytes(_ word: Substring) -> Data? {
        var bytes = Data()
        var input = word.makeIterator()
        while let char = input.next() {
            if char == "=" {
                guard let high = input.next()?.hexDigitValue, let low = input.next()?.hexDigitValue else { return nil }
                bytes.append(UInt8(high * 16 + low))
            } else if let byte = char.asciiValue {
                bytes.append(char == "_" ? 32 : byte)
            } else {
                return nil
            }
        }
        return bytes
    }
}
