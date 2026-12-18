import Foundation

// Each error should prevent a handoff. Trim only for validation, never for output.
@main
struct TransferTests {
    static func main() {
        let raw = "  สวัสดี Café 🧑🏽‍💻\n\nA & B <script>\t\n"
        let mixed = "เอาที่เลือกไปใส่ TextEdit"
        let cases: [(String, String?, String?, Result<String, TransferError>)] = [
            ("direct preserves bytes", raw, nil, .success(raw)),
            ("typed Thai", raw, mixed, .success(raw)),
            ("typed English", raw, "  to TEXTEDIT\n", .success(raw)),
            ("typed short command", raw, "TextEdit", .success(raw)),
            ("typed Thai synonym", raw, "คัดลอกไป TextEdit", .success(raw)),
            ("typed English copy", raw, "copy to TextEdit", .success(raw)),
            ("no switching during transfer", raw, "open Safari", .failure(.unknownCommand)),
            ("missing", nil, nil, .failure(.empty)),
            ("empty", "", mixed, .failure(.empty)),
            ("spaces", "  \n\t\u{A0}", nil, .failure(.empty)),
            ("embedded NUL", "x\u{0}y", nil, .failure(.invalid)),
            ("command required in typed mode", raw, " ", .failure(.unknownCommand)),
            ("no arbitrary commands", "body", "ส่งให้คนอื่น", .failure(.unknownCommand)),
            ("input is inert", "ส่งให้คนอื่น", nil, .success("ส่งให้คนอื่น")),
        ]
        var failed = 0
        for (label, text, command, expected) in cases {
            let actual = Transfer.prepare(text, command: command)
            switch (actual, expected) {
            case (.success(let value), .success(let want)) where value.utf8.elementsEqual(want.utf8): break
            case (.failure(let error), .failure(let want)) where error == want: break
            default:
                print("FAIL", label)
                failed += 1
            }
        }
        print("Transfer:", cases.count - failed, "/", cases.count)
        if failed > 0 { exit(1) }
    }
}
