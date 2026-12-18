import Foundation

enum LocalApp: String, Equatable, Sendable {
    case safari = "Safari", textEdit = "TextEdit"
}

enum ScrollDirection: Equatable, Sendable {
    case up, down
}

enum LocalCommand: Equatable, Sendable {
    case open(LocalApp)
    case scroll(ScrollDirection, Int)
    case transfer
    case stop

    // Parse only the command field. Selection text is never a source of commands.
    static func parse(_ input: String) -> LocalCommand? {
        let phrase = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ")

        switch phrase {
        case "หยุด", "stop": return .stop
        case "เอาที่เลือกไปใส่ textedit", "คัดลอกไป textedit", "to textedit", "copy to textedit", "textedit":
            return .transfer
        default: break
        }

        if let app = phrase.wholeMatch(of: /(?:เปิด ?|กลับ(?:ไป)? ?|สลับไป ?|open |switch to )(safari|textedit)/) {
            return .open(app.1 == "safari" ? .safari : .textEdit)
        }
        guard let scroll = phrase.wholeMatch(of: /(?:เลื่อน ?|scroll )(ขึ้น|ลง|up\b|down\b)(.*)/),
              let pages = pageCount(scroll.2) else { return nil }
        let direction: ScrollDirection = scroll.1 == "ขึ้น" || scroll.1 == "up" ? .up : .down
        return .scroll(direction, pages)
    }

    private static func pageCount(_ tail: Substring) -> Int? {
        if tail.isEmpty { return 1 }
        let count = tail.wholeMatch(of: #/ ?ทีละ ?หน้า ?(\S+?) ?ครั้ง/#)?.1
            ?? tail.wholeMatch(of: #/ ?(\S+?)(?: ?หน้า| ?ครั้ง| pages?)?/#)?.1
        switch count {
        case "1", "๑", "หนึ่ง", "one": return 1
        case "2", "๒", "สอง", "two": return 2
        case "3", "๓", "สาม", "three": return 3
        default: return nil
        }
    }
}
