# DiveZap

**An open-source alternative to OpenAI Skydive for macOS, in early development.**

DiveZap is an independent project licensed under [Apache 2.0](LICENSE). Our goal is to let you control Mac apps by voice or text, with everyday commands running locally and optional cloud assistance for more complex tasks.

**What works today**

Select text in Safari and send it to a new TextEdit document using a menu command or a short typed instruction in Thai or English. The app works offline, requires no API key, and leaves your clipboard unchanged.

**Planned features**

Voice input, AI planning, and support for more apps are on the roadmap. The current prototype only handles the Safari-to-TextEdit workflow.

## Build from source

Use Xcode with Swift 6 on macOS 26. Quit any running copy of DiveZap before opening a new build.

```sh
git clone https://github.com/Tenkris/divezap.git
cd divezap
make test
make
open .build/DiveZap.app
```

Select text on a webpage, then choose **Safari → Services → DiveZap to TextEdit**. Save the new document with ⌘S. The menu bar app also includes a local sample page and an optional typed command prompt.

## ลองใช้งาน

DiveZap เป็นโครงการโอเพนซอร์สอิสระที่กำลังพัฒนาเป็นทางเลือกสำหรับผู้ใช้ OpenAI Skydive บน Mac ตอนนี้ส่งข้อความที่เลือกใน Safari ไปยังเอกสารใหม่ใน TextEdit ได้ผ่านเมนูหรือคำสั่งพิมพ์ ทำงานออฟไลน์ได้โดยไม่ต้องใช้ API key ส่วนการสั่งด้วยเสียงและการใช้ AI วางแผนยังอยู่ในแผนพัฒนา

1. สร้างแอปจากซอร์สตามขั้นตอนด้านบนแล้วเปิด **DiveZap.app** หนึ่งครั้ง ไอคอนข้อความพร้อมเครื่องหมายบวกจะอยู่ในแถบเมนูด้านบน แอปไม่มีหน้าต่างหลัก
2. เปิดเว็บไซต์ใน Safari หรือตรงไอคอน DiveZap เลือก **เปิดหน้าทดลองใน Safari** แล้วกดปุ่ม **เลือกข้อความ** ข้างตัวอย่าง
3. ไปที่แถบเมนู **Safari → Services → DiveZap to TextEdit** บน Mac ภาษาไทยให้มองหาเมนู **บริการ** ใต้ Safari
4. TextEdit จะเปิดเอกสารใหม่พร้อมข้อความที่เลือก บันทึกเองด้วย ⌘S หากต้องการเก็บไว้

**โหมดคำสั่งพิมพ์** จากไอคอน DiveZap เปิด **พิมพ์คำสั่งก่อนเปิดเอกสาร** แล้วทำข้อ 2–3 อีกครั้ง ลองพิมพ์ “เอาที่เลือกไปใส่ TextEdit”, “คัดลอกไป TextEdit”, “TextEdit” หรือ “to TextEdit” กดยกเลิกเพื่อไม่สร้างเอกสาร โหมดนี้ปิดอยู่เมื่อเริ่มแอปใหม่

ถ้าเมนูไม่ปรากฏ ให้ตรวจว่าเลือกข้อความจริงและเปิด DiveZap แล้ว ลองดูที่ System Settings → Keyboard → Keyboard Shortcuts → Services ค้นหา DiveZap to TextEdit และตรวจว่ารายการถูกเปิดอยู่ สามารถตั้งคีย์ลัดผ่านหน้าดังกล่าวได้เอง แอปไม่ได้เปลี่ยนคีย์ลัดระบบ

## วิธีทำงานและข้อจำกัด

- [Services ของ macOS](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/properties.html) จำกัดการแสดงเมนูที่ Safari และให้ Safari ส่งข้อความจากการเลือกมาโดยตรง ตัวแอปไม่ต้องใช้สิทธิ์ Accessibility, Screen Recording, Automation หรือไมโครโฟน
- เราเลือกใช้ Services เพราะระหว่างทดสอบ Safari มีข้อความที่เลือกอยู่ แต่ AXSelectedText ของพื้นที่เว็บให้ค่าว่าง ส่วนการอ่านผ่านช่วงอักขระของ WebKit ใช้สำหรับยืนยันผลในชุดทดสอบเท่านั้น
- ข้อมูลต้นทางเป็นตัวอักษรล้วน ไม่ดึงรูปแบบ ลิงก์ หรือรูปภาพติดมาจากหน้าเว็บ แอปนำข้อความไปสร้าง RTF ใหม่ด้วย AppKit เพื่อให้ข้อความที่คล้าย HTML ยังคงปรากฏตามตัวอักษร การส่งแบบข้อความธรรมดาโดยตรงทำให้ TextEdit ในเครื่องทดสอบปฏิเสธตัวอย่างข้อ 8
- ส่งผ่าน [NSPerformService](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/using.html) ไปยังบริการสร้างเอกสารใหม่ของ TextEdit หนึ่งครั้ง ไม่มีการจำลองคีย์ลัดวางข้อความ ไม่มีคำสั่งเขียนทับเอกสารที่เปิดอยู่ ไม่มีไฟล์พักข้อมูล บอร์ดชั่วคราวแยกแต่ละงานจะถูกคืนหลัง 30 วินาทีหรือเมื่อออกจากแอปตามปกติ ไม่มีการอ่านหรือเขียนคลิปบอร์ดหลัก
- หลังส่งแล้ว TextEdit จัดการเอกสารและการกู้คืนหน้าต่างเอง แอปไม่ได้อ่านเอกสารกลับระหว่างการใช้งานจริง ถ้าปลายทางแสดงข้อผิดพลาด ให้ตรวจหน้าต่างก่อนลองใหม่
- รองรับเฉพาะสิ่งที่ Safari ส่งเป็นข้อความได้ ไม่อ่านจากภาพหรือ canvas ไม่มีการสแกนหน้าเว็บหรือเก็บประวัติ
- แอปที่สร้างด้วย Makefile ลงนามแบบ ad hoc สำหรับใช้ในเครื่อง ยังไม่ได้ notarize เพื่อแจกจ่ายทั่วไป

## พัฒนาต่อ

ต้องใช้ Xcode พร้อม Swift 6 บน macOS 26 หาก DiveZap รุ่นก่อนกำลังทำงานอยู่ ให้ออกจาก DiveZap ผ่านแถบเมนูก่อนเปิด build ใหม่

ไม่มีไลบรารีภายนอก โค้ดอยู่ใน Sources ส่วน Info.plist กำหนดเมนูรับข้อความจาก Safari ใช้สัญญาอนุญาต [Apache-2.0](LICENSE)

### ทดสอบกับแอปจริง

ใช้ Mac สำหรับทดสอบที่มีสิทธิ์ Accessibility สำหรับโปรแกรมที่รันชุดทดสอบเท่านั้น เปิด DiveZap ในโหมดปกติแล้วเปิด [หน้าตัวอย่าง](Tests/Safari.html) ใน Safari ให้เป็นแท็บปัจจุบัน

```sh
open -a Safari Tests/Safari.html
make live
```

ชุดทดสอบใช้ Accessibility กดปุ่มในหน้าเฉพาะกิจ สั่งเมนูจริง อ่านเอกสารใหม่เทียบ UTF-8 และตรวจหมายเลขการเปลี่ยนแปลงของคลิปบอร์ดโดยไม่อ่านเนื้อหา ระหว่างทดสอบอย่าสลับหน้าต่าง แก้ไขเอกสารทดสอบ หรือคัดลอกข้อมูล ชุดทดสอบจะปิดร่างใหม่ที่ยังไม่มีไฟล์เฉพาะเมื่อเนื้อหาตรงกับตัวอย่างเท่านั้น ถ้าการตรวจล้มเหลวจะหยุดและอาจเหลือร่างทดสอบให้ตรวจด้วยตนเอง

### ผลทดสอบต้นแบบ

ทดสอบบน Apple Silicon, macOS 26.2 และ Swift 6.3.2

| รายการ | ผล |
|---|---|
| คำสั่งและการตรวจข้อมูลเข้า | ผ่าน 12/12 |
| แปลงข้อความเป็น RTF แล้วอ่านกลับ | ผ่าน 4/4 |
| เลือกข้อความจาก Safari และเปิดใน TextEdit | ผ่าน 10/10 ข้อความตรงทุกไบต์ UTF-8 |
| เปิดเอกสารแรกค้างไว้ขณะส่งอีก 9 ครั้ง | ข้อความในร่างแรกไม่เปลี่ยน |
| ยกเลิกจากหน้าพิมพ์คำสั่ง | ไม่มีเอกสารใหม่ |
| พิมพ์ “เอาที่เลือกไปใส่ TextEdit” | ได้เอกสารใหม่ตรงตามตัวอย่าง |
| คลิปบอร์ดหลักขณะทดสอบ | หมายเลขการเปลี่ยนแปลงคงเดิม |

ผลข้างต้นมาจากหน้า HTML ในชุดทดสอบและ TextEdit ที่เปิดอยู่บนเครื่องนี้ ยังไม่ได้ทดสอบกับทุกเว็บไซต์หรือทุกเวอร์ชันของ macOS
