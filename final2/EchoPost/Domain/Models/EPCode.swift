import Foundation

enum EPCode {
    /// QR payloads are codes, never arbitrary URLs or instructions.
    static func scannedCode(_ payload: String) -> String? {
        let value = payload.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let pattern = #"^(?:EP[- ]?)?[A-HJ-NP-Z2-9]{4}[- ]?[A-HJ-NP-Z2-9]{4}[- ]?[A-HJ-NP-Z2-9]{2}$"#
        guard value.range(of: pattern, options: .regularExpression) != nil else { return nil }
        let code = normalize(value)
        guard code.count == 10 else { return nil }
        return "EP-" + code.prefix(4) + "-" + code.dropFirst(4).prefix(4) + "-" + code.suffix(2)
    }

    /// Pasting a share message may supply a code, never a new server.
    static func sharedCode(_ text: String, endpoint: String) -> String? {
        if let code = scannedCode(text) { return code }
        let lines = text.split(whereSeparator: { $0.isNewline }).map(String.init)
        guard lines.count == 3, lines[0] == "EchoPost", lines[2] == endpoint else { return nil }
        return scannedCode(lines[1])
    }

    static func normalize(_ input: String) -> String {
        var result = input.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        // An unprefixed ten-character code can itself start with EP.
        if result.count == 12, result.hasPrefix("EP") { result.removeFirst(2) }
        return result
    }
}
