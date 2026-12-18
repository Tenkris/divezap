import Foundation

@main
struct SpokenCommandTests {
    static func main() {
        let cases: [(String, LocalCommand?)] = [
            (" เปิดซาฟารี. ", .open(.safari)), ("Open Safari!", .open(.safari)),
            ("กลับไป Text Edit", .open(.textEdit)), ("เปิดเท็กซ์เอดิท", .open(.textEdit)),
            ("เลื่อนลงทีละหน้า 3 ครั้ง", .scroll(.down, 3)), ("Scroll ลงสองหน้า", .scroll(.down, 2)),
            ("เลื่อนขึ้น 1 หน้า.", .scroll(.up, 1)), ("scroll up two pages.", .scroll(.up, 2)),
            ("เอาที่เลือกไปใส่ Text Edit", .transfer), ("หยุด!", .stop),
            ("เปิด, Safari", .open(.safari)), ("เลื่อนลงทีแล้วหน้า สามครั้ง", .scroll(.down, 3)),
            ("เลื่อนขึ้นทีและหน้า 2 ครั้ง", .scroll(.up, 2)), ("ยุด", .stop),
            ("เปิด, เลื่อน", nil), ("เลื่อนลงทีแล้วหน้า 4 ครั้ง", nil), ("เปิด, Safari, TextEdit", nil),
            ("", nil), ("เปิดเพลง", nil), ("เปิด Safari แล้วปิด", nil),
            ("เปิด Safari. เปิด Text Edit.", nil), ("เลื่อนลง 4 ครั้ง", nil),
            ("don't open Safari", nil), ("เปิด Safari?", nil), ("open Safari.app", nil)
        ]
        for (text, expected) in cases {
            precondition(LocalCommand.spoken(text) == expected, text)
        }
        print("Voice phrases:", cases.count, "passed")
    }
}
