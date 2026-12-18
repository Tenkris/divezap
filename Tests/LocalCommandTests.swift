import Foundation

@main
struct LocalCommandTests {
    static func main() {
        let cases: [(String, LocalCommand?)] = [
            ("เปิด Safari", .open(.safari)),
            (" สลับไป  Safari ", .open(.safari)),
            ("กลับไป TextEdit", .open(.textEdit)),
            ("กลับ TextEdit", .open(.textEdit)),
            ("เปิดTextEdit", .open(.textEdit)),
            ("OPEN\tsafari", .open(.safari)),
            ("Switch to TextEdit", .open(.textEdit)),
            ("TextEdit", .transfer),
            ("  to TEXTEDIT\n", .transfer),
            ("คัดลอกไป TextEdit", .transfer),
            ("เอาที่เลือกไปใส่ TextEdit", .transfer),
            ("copy to TextEdit", .transfer),
            ("หยุด", .stop),
            ("Stop", .stop),
            ("เลื่อนลง", .scroll(.down, 1)),
            ("เลื่อนขึ้นหนึ่งหน้า", .scroll(.up, 1)),
            ("เลื่อน ลง สอง หน้า", .scroll(.down, 2)),
            ("เลื่อนขึ้น ๒ หน้า", .scroll(.up, 2)),
            ("เลื่อนลงสามหน้า", .scroll(.down, 3)),
            ("เลื่อนลงทีละหน้า 3 ครั้ง", .scroll(.down, 3)),
            ("เลื่อนขึ้นทีละหน้าสองครั้ง", .scroll(.up, 2)),
            ("scroll ลง 3 หน้า", .scroll(.down, 3)),
            ("scroll ขึ้น ๑ หน้า", .scroll(.up, 1)),
            ("scroll DOWN", .scroll(.down, 1)),
            ("scroll up 1 page", .scroll(.up, 1)),
            ("scroll up one page", .scroll(.up, 1)),
            ("scroll down two pages", .scroll(.down, 2)),
            ("scroll up three", .scroll(.up, 3)),
            ("scroll down 3 pages", .scroll(.down, 3)),

            // Never infer an app, silently clamp a count, or accept part of a command.
            ("", nil), ("   ", nil), ("Safari", nil), ("เปิด Terminal", nil),
            ("open Safari.app", nil), ("open https://example.com", nil),
            ("เอาไปให้หน่อย", nil), ("สรุปที่เลือกเป็นไทย 3 ข้อใน TextEdit", nil),
            ("เลื่อน 2 หน้า", nil), ("เลื่อนขึ้นลง", nil), ("เลื่อนลง 0 หน้า", nil),
            ("เลื่อนลง ๔ หน้า", nil), ("เลื่อนลงสี่หน้า", nil), ("เลื่อนลงทีละหน้า 4 ครั้ง", nil),
            ("เลื่อนลงทีละหน้า 2 หน้า", nil), ("เลื่อนขึ้นทีละหน้า 3", nil),
            ("เลื่อนลง 2 หน้า 3 ครั้ง", nil), ("scroll down\n3 pages", nil),
            ("scroll down 4 pages", nil), ("scroll up -1", nil), ("scroll down 1.5", nil),
            ("scroll up 12", nil), ("scroll downthree", nil), ("scroll up or down", nil),
            ("open Safari; open TextEdit", nil), ("เปิด Safari\nหยุด", nil),
            ("to TextEdit\u{0}", nil), ("do not stop", nil),
        ]
        var failed = 0
        for (phrase, expected) in cases {
            let actual = LocalCommand.parse(phrase)
            if actual != expected {
                print("FAIL", phrase.debugDescription, "expected", expected as Any, "got", actual as Any)
                failed += 1
            }
        }
        print("Local commands:", cases.count - failed, "/", cases.count)
        if failed > 0 { exit(1) }
    }
}
