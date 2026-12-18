# DiveZap

**An open-source alternative to OpenAI Skydive for macOS, in early development.**

DiveZap is an independent [Apache 2.0](LICENSE) project. It runs a small set of Thai and English commands on your Mac. Open Safari or TextEdit, scroll a Safari page, or send selected text to a new TextEdit document. These commands work offline without an API key. Voice and optional cloud assistance are planned.

## Build from source

Use Xcode 26 with Swift 6.2 or later on macOS 26. Quit any running copy of DiveZap before opening a new build.

```sh
git clone https://github.com/Tenkris/divezap.git
cd divezap
make test
make
open .build/DiveZap.app
```

## Try the local commands

Click the bolt in the menu bar and choose **พิมพ์คำสั่ง…** (Type a command). Type a command and press Return or pick a quick action. The floating panel keeps the current app in front.

| Action | ไทย | English |
|---|---|---|
| Open or switch apps | เปิด Safari · กลับไป TextEdit | open Safari · switch to TextEdit |
| Scroll the front Safari page | เลื่อนลงทีละหน้า 3 ครั้ง · เลื่อนขึ้นหนึ่งหน้า | scroll down 3 pages · scroll up |
| Send a Safari selection in typed mode | เอาที่เลือกไปใส่ TextEdit | copy to TextEdit |
| Cancel a prompt | หยุด | stop |

**Scrolling** requires DiveZap to have Accessibility access. Use **System Settings → Privacy & Security → Accessibility** to add the built app or revoke access. Return to a scrollable Safari page and try again. Opening apps and using the Safari Service work without this permission.

**Stop** with **หยุด** on the panel or in the menu, or press **⌃⌥⌘.** (Control + Option + Command + period) from another app. If the shortcut is unavailable the menu shows **คีย์ลัดไม่พร้อมใช้**. Stop cancels remaining steps. It cannot undo a scroll or recall a request already sent to macOS.

**Copy a selection** by highlighting text in Safari and choosing **Safari → Services → DiveZap to TextEdit**. To type the transfer command first, enable **พิมพ์คำสั่งก่อนเปิดเอกสาร** in DiveZap and invoke the same Service. Only the Service supplies the selected text. The general command panel shows instructions if a selection is missing. Save the new document with ⌘S.

## ลองใช้งาน

DiveZap เป็นโครงการโอเพนซอร์สอิสระสำหรับผู้ใช้ Mac ที่ต้องการทางเลือกแทน OpenAI Skydive ตอนนี้สั่งงานได้ด้วยการพิมพ์ภาษาไทย อังกฤษ หรือผสมกัน เช่น `scroll ลง 3 หน้า` ทุกคำสั่งทำงานในเครื่อง

### เปิดแอป เลื่อนหน้า และหยุดกลางงาน

1. เปิด **DiveZap.app** แล้วคลิกไอคอนสายฟ้าบนแถบเมนู เลือก **พิมพ์คำสั่ง…** ลองพิมพ์ `เปิด Safari` แล้วกด Return
2. เลือก **เปิดหน้าทดลองใน Safari** จากเมนู DiveZap แล้วกดลิงก์ **ไปลองเลื่อนหน้าและหยุดกลางงาน** ในหน้าตัวอย่าง
3. เปิดช่องพิมพ์อีกครั้ง พิมพ์ `เลื่อนลงทีละหน้า 3 ครั้ง` ถ้าแถบลอยแจ้งว่าต้องใช้สิทธิ์ ให้กด **เปิดการตั้งค่า Accessibility…** เพิ่ม DiveZap แล้วกลับมาที่ Safari และสั่งใหม่
4. เมื่อเห็น **หน้า 1/3** กด **หยุด** บนแถบลอยหรือในเมนู หรือกด **⌃⌥⌘.** จากแอปอื่น หน้าที่เหลือจะไม่เลื่อนต่อ สิ่งที่ทำเสร็จหรือส่งให้ macOS ไปแล้วจะไม่ถูกย้อนกลับ
5. พิมพ์ `เลื่อนขึ้นหนึ่งหน้า` เพื่อกลับไปจุดเริ่มต้น ลอง `เปิด TextEdit` แล้วสั่ง `กลับไป Safari`

### ส่งข้อความที่เลือกไปยัง TextEdit

1. เลือกข้อความใน Safari หรือกด **เลือกข้อความ** ข้างตัวอย่างในหน้าทดลอง
2. เลือก **Safari → Services → DiveZap to TextEdit** บน Mac ภาษาไทยให้มองหาเมนู **บริการ** ใต้ Safari
3. TextEdit จะเปิดเอกสารใหม่พร้อมข้อความที่เลือก บันทึกเองด้วย ⌘S หากต้องการเก็บไว้

ถ้าต้องการพิมพ์ก่อนส่ง ให้เปิด **พิมพ์คำสั่งก่อนเปิดเอกสาร** ในเมนู DiveZap แล้วทำข้อ 1–2 อีกครั้ง พิมพ์ “เอาที่เลือกไปใส่ TextEdit”, “คัดลอกไป TextEdit”, “TextEdit” หรือ “to TextEdit” ในแถบลอย กดยกเลิกเพื่อไม่สร้างเอกสาร โหมดนี้ปิดอยู่เมื่อเริ่มแอปใหม่

ถ้าเมนูไม่ปรากฏ ให้ตรวจว่าเลือกข้อความจริงและเปิด DiveZap แล้ว ดูที่ System Settings → Keyboard → Keyboard Shortcuts → Services ค้นหา DiveZap to TextEdit และตรวจว่ารายการเปิดอยู่ สามารถตั้งคีย์ลัดสำหรับบริการนี้ได้เอง

## ขอบเขตและความเป็นส่วนตัว

- รับทีละงาน ถ้ามีงานอยู่ให้หยุดหรือรอให้จบก่อน คำสั่งเปิดแอปจำกัดเฉพาะ Safari กับ TextEdit ไม่มีการเรียก shell จากข้อความที่พิมพ์ ไม่มีการเรียกบริการ AI หรือเก็บประวัติคำสั่ง
- เลื่อนทีละหนึ่งความสูงของพื้นที่เว็บ สูงสุด 3 ครั้ง เว้นช่วง 1.2 วินาทีระหว่างหน้า ตรวจแอป หน้าต่าง พื้นที่เว็บ และแถบเลื่อนก่อนทำแต่ละครั้ง หยุดเมื่อเปลี่ยนเป้าหมายหรือยืนยันการเลื่อนไม่ได้ บางเว็บที่เลื่อนเฉพาะกรอบด้านในอาจใช้ไม่ได้
- สิทธิ์ Accessibility ของ macOS กว้างกว่าขอบเขตที่ DiveZap ใช้ ตัวแอปควบคุมเฉพาะแถบเลื่อนแนวตั้งของหน้า Safari ที่อยู่ด้านหน้า การเลื่อนไม่อ่านเนื้อหาหรือ URL ของเว็บ ปิดสิทธิ์ได้ที่ **System Settings → Privacy & Security → Accessibility** แอปลงนามแบบ ad hoc สำหรับใช้ในเครื่อง หลังสร้างใหม่อาจต้องเพิ่มสิทธิ์อีกครั้ง
- คีย์ลัดหยุดลงทะเบียนเฉพาะปุ่มชุดเดียว ไม่ดักฟังการพิมพ์ปุ่มอื่น ไม่มีการขอสิทธิ์ไมโครโฟนหรือบันทึกหน้าจอ
- [Services ของ macOS](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/properties.html) ให้ Safari ส่งข้อความที่เลือกมาโดยตรง ไม่อ่านคลิปบอร์ดหลัก ไม่ใช้ข้อความจากเว็บเป็นคำสั่ง ไม่อ่านข้อความจากภาพหรือ canvas
- แอปสร้าง RTF จากตัวอักษรล้วนเพื่อให้ข้อความที่คล้าย HTML ยังแสดงตามตัวอักษร ส่งผ่าน [NSPerformService](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/using.html) ไปยังบริการสร้างเอกสารใหม่หนึ่งครั้ง ไม่จำลองการกดวางหรือแก้เอกสารเดิม บอร์ดชั่วคราวแยกแต่ละงานจะถูกคืนหลัง 30 วินาทีหรือเมื่อออกจากแอปตามปกติ
- สถานะส่งสำเร็จหมายถึงส่งคำขอให้ระบบแล้ว แอปไม่ได้อ่านเอกสารกลับระหว่างใช้งานจริง ถ้า TextEdit แสดงข้อผิดพลาด ให้ตรวจหน้าต่างก่อนลองใหม่

## Tests

`make test` runs parser, command runner, transfer and encoding tests without driving other apps. The two opt-in tests below use a local HTML fixture and require Accessibility access for the test runner. Use a test Mac, leave the fixture in front and avoid switching windows or copying text during the run.

```sh
# With DiveZap running, start at the top of the local fixture.
open -a Safari Tests/Safari.html
make live-scroll
make live
```

- `make live-scroll` uses the test process to run the same command panel, runner and Safari controller as the app. It presses the overlay Stop button after page one, checks that scrolling stops, verifies both directions and checks that a background Safari window cannot be scrolled. This test uses the runner's permission. To check the app's own permission, run the manual demo above.
- `make live` opens TextEdit and Safari through DiveZap's menu, checks foreground focus and runs ten Safari Service transfers plus typed confirmation and cancellation. The driver checks UTF-8 bytes, keeps the first test document open and checks the clipboard change count. It only closes matching unsaved documents it created. On failure it may leave test documents open for inspection.
- To check the global shortcut manually, start a three-page scroll in Safari, wait for **หน้า 1/3** and press **⌃⌥⌘.**. Repeat while switching to TextEdit instead. In both cases Safari should stay on the first page reached.

Tested with a local fixture on Apple Silicon, macOS 26.2 and Swift 6.3.2. Safari accessibility layouts can vary by website and macOS version.
