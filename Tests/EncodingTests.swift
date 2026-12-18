import AppKit

@main @MainActor
struct EncodingTests {
    static func main() throws {
        let inputs = [
            "<title>Books & Tea</title>",
            "{\\rtf1\\ansi text to keep verbatim}",
            "  สวัสดี 🌿\n\nCafé 🚴🏽‍♀️\t ",
            "file:///tmp/this-is-text.txt",
        ]
        for value in inputs {
            let data = try TextEditPayload.encode(value)
            let result = try? NSAttributedString(
                data: data, options: [.documentType: NSAttributedString.DocumentType.rtf],
                documentAttributes: nil
            )
            guard let result, result.string.utf8.elementsEqual(value.utf8) else {
                print("FAIL changed UTF-8")
                exit(1)
            }
            result.enumerateAttributes(in: NSRange(location: 0, length: result.length)) { attrs, _, _ in
                if attrs[.link] != nil || attrs[.attachment] != nil {
                    print("FAIL active content")
                    exit(1)
                }
            }
        }
        print("TextEdit encoding:", inputs.count, "/", inputs.count)
    }
}
