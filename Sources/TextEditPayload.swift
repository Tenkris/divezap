import AppKit

@MainActor
enum TextEditPayload {
    static func encode(_ text: String) throws -> Data {
        // Some selections starting with "<title>" fail in TextEdit's plain-text
        // Service. Encode literal characters ourselves. Never parse page markup.
        let content = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 13)])
        return try content.data(
            from: NSRange(location: 0, length: content.length),
            documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
        )
    }
}
