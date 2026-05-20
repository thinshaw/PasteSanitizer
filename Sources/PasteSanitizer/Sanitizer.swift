import Foundation

struct SanitizeResult {
    let original: String
    let text: String
    let changes: [String]
    var wasChanged: Bool { !changes.isEmpty }
}

enum Sanitizer {
    static func sanitize(_ input: String) -> SanitizeResult {
        var s = input
        var changes: [String] = []

        // Strip invisible / bidi control characters
        let invisible: [Character] = [
            "\u{200B}", // zero-width space
            "\u{200C}", // zero-width non-joiner
            "\u{200D}", // zero-width joiner
            "\u{FEFF}", // BOM / zero-width no-break space
            "\u{00AD}", // soft hyphen
            "\u{200E}", // LTR mark
            "\u{200F}", // RTL mark
            "\u{202A}", // LTR embedding
            "\u{202B}", // RTL embedding
            "\u{202C}", // pop directional formatting
            "\u{202D}", // LTR override
            "\u{202E}", // RTL override
            "\u{2066}", // LTR isolate
            "\u{2067}", // RTL isolate
            "\u{2068}", // first strong isolate
            "\u{2069}", // pop directional isolate
        ]
        let before = s
        s = s.filter { !invisible.contains($0) }
        if s != before {
            let count = before.count - s.count
            changes.append("\(count) invisible character\(count == 1 ? "" : "s")")
        }

        // Non-breaking spaces → regular space
        let nbspCount = s.unicodeScalars.filter { $0.value == 0x00A0 }.count
        if nbspCount > 0 {
            s = s.replacingOccurrences(of: "\u{00A0}", with: " ")
            changes.append("\(nbspCount) non-breaking space\(nbspCount == 1 ? "" : "s")")
        }

        // Smart/curly quotes → straight quotes
        var quoteCount = 0
        for (curly, straight) in [("\u{201C}", "\""), ("\u{201D}", "\""),
                                   ("\u{2018}", "'"),  ("\u{2019}", "'")] {
            let n = s.components(separatedBy: curly).count - 1
            if n > 0 { quoteCount += n; s = s.replacingOccurrences(of: curly, with: straight) }
        }
        if quoteCount > 0 {
            changes.append("\(quoteCount) smart quote\(quoteCount == 1 ? "" : "s")")
        }

        // Em/en dashes → hyphen
        var dashCount = 0
        for dash in ["\u{2014}", "\u{2013}"] {
            let n = s.components(separatedBy: dash).count - 1
            if n > 0 { dashCount += n; s = s.replacingOccurrences(of: dash, with: "-") }
        }
        if dashCount > 0 {
            changes.append("\(dashCount) em/en dash\(dashCount == 1 ? "" : "es")")
        }

        // Normalize CRLF / CR → LF
        s = s.replacingOccurrences(of: "\r\n", with: "\n")
        s = s.replacingOccurrences(of: "\r", with: "\n")

        return SanitizeResult(original: input, text: s, changes: changes)
    }
}
