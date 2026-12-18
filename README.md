# DiveZap

**An open-source alternative to OpenAI Skydive for macOS, in early development.**

DiveZap is an independent [Apache 2.0](LICENSE) project. It runs a small set of Thai and English commands on your Mac. Open Safari or TextEdit, scroll a Safari page, or send selected text to a new TextEdit document. These commands work offline without an API key. Type commands or hold a shortcut to speak Thai and English with local WhisperKit transcription. Optional cloud assistance is planned.

## Build from source

Use Xcode 26 with Swift 6.2 or later on macOS 26. Quit any running copy of DiveZap before opening a new build.

```sh
git clone https://github.com/Tenkris/divezap.git
cd divezap
make test
make
open .build/DiveZap.app
```

## Push to talk

The build fetches [WhisperKit 1.2.0](https://github.com/argmaxinc/argmax-oss-swift/tree/v1.2.0) with SwiftPM. For voice, install a multilingual model and its tokenizer once while online. The menu bar app never downloads them. You can skip this step for typing and Safari Services.

```sh
make voice-setup
# Optional second model for comparison
make voice-setup VOICE_MODEL=turbo
```

1. In the bolt menu, choose **เตรียมสั่งด้วยเสียง…** and allow microphone access. Wait for **พร้อมแล้ว**. Core ML can take minutes to prepare the model. Setup records no audio.
2. Hold **⌃⌥⌘Space** (Control + Option + Command + Space). Wait for **กำลังฟัง**, say one command such as `เปิด Safari`, `Scroll ลงสองหน้า` or `scroll up two pages`, then release. Commands matching the local grammar run immediately. You can edit an unrecognized transcript or cancel it.
3. For a selection, enable **พิมพ์คำสั่งก่อนเปิดเอกสาร**, select text in Safari, then choose **Safari → Services → DiveZap to TextEdit**. Hold the voice shortcut in the confirmation panel and say `copy to TextEdit`. Only the Service supplies a selection.
4. Press **⌃⌥⌘.** or click **หยุด** to discard speech or cancel remaining work. Voice input is unavailable during a running command. Holding for 10 seconds cancels the clip. If the clip is silent, files are missing or microphone access is denied, you can still type.

Small is the default when installed. Use **โมเดลเสียง** to switch models for this session. The installer verifies pinned files in `~/Library/Application Support/DiveZap/{small,turbo}`. Run it again to repair missing files. To uninstall a model, quit DiveZap and remove just that model's folder. Leave several GB free for Core ML temporary files, especially for Turbo. The [Argmax runtime](https://github.com/argmaxinc/argmax-oss-swift/blob/v1.2.0/LICENSE) and [Core ML models](https://huggingface.co/argmaxinc/whisperkit-coreml) are MIT licensed. Tokenizers come from [Whisper Small](https://huggingface.co/openai/whisper-small) and [Whisper Large v3](https://huggingface.co/openai/whisper-large-v3).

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

DiveZap เป็นโครงการโอเพนซอร์สอิสระสำหรับผู้ใช้ Mac ที่ต้องการทางเลือกแทน OpenAI Skydive ตอนนี้สั่งงานได้ด้วยการพูดหรือพิมพ์ภาษาไทย อังกฤษ หรือผสมกัน เช่น `scroll ลง 3 หน้า` ทุกคำสั่งทำงานในเครื่อง

### กดค้างเพื่อพูด

1. เชื่อมต่ออินเทอร์เน็ตเพื่อติดตั้งโมเดลครั้งแรกด้วย `make voice-setup` จากโฟลเดอร์โปรเจกต์ หลังจากนั้นปิดเน็ตได้
2. คลิกสายฟ้า เลือก **เตรียมสั่งด้วยเสียง…** อนุญาตไมค์ แล้วรอข้อความ **พร้อมแล้ว** ครั้งแรกอาจใช้เวลาหลายนาที ระหว่างเตรียมแอปจะยังไม่ฟัง
3. กด **⌃⌥⌘Space** ค้างไว้ รอเห็น **กำลังฟัง** พูดว่า “เปิด Safari” หรือ “Scroll ลงสองหน้า” แล้วปล่อย ถ้าพูดเกิน 10 วินาที ระบบจะทิ้งเสียงทั้งชุด เมื่อแอปฟังไม่เข้าใจให้แก้ข้อความในช่องพิมพ์หรือยกเลิก
4. หากต้องการส่งข้อความ ให้เปิด **พิมพ์คำสั่งก่อนเปิดเอกสาร** แล้วเรียกบริการจาก Safari ตามขั้นตอนด้านล่าง เมื่อเห็นช่องพิมพ์ให้กดค้างแล้วพูด “เอาที่เลือกไปใส่ TextEdit” หรือ “copy to TextEdit” หากฟังชื่อแอปผิด ให้พิมพ์ `TextEdit` แล้วกด Return
5. ขณะฟัง ถอดเสียง หรือเลื่อนหน้า ให้กด **⌃⌥⌘.** หรือคลิก **หยุด** เพื่อยกเลิก ระหว่างทำงานแอปจะไม่รับคำสั่งเสียงแทรก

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

- รับทีละงาน ถ้ามีงานอยู่ให้หยุดหรือรอให้จบก่อน คำสั่งเปิดแอปจำกัดเฉพาะ Safari กับ TextEdit ไม่ส่งคำสั่งไปยัง shell หรือบริการออนไลน์ และไม่เก็บประวัติคำสั่ง
- เลื่อนทีละหนึ่งความสูงของพื้นที่เว็บ สูงสุด 3 ครั้ง เว้นช่วง 1.2 วินาทีระหว่างหน้า ตรวจแอป หน้าต่าง พื้นที่เว็บ และแถบเลื่อนก่อนทำแต่ละครั้ง หยุดเมื่อเปลี่ยนเป้าหมายหรือยืนยันการเลื่อนไม่ได้ บางเว็บที่เลื่อนเฉพาะกรอบด้านในอาจใช้ไม่ได้
- สิทธิ์ Accessibility ของ macOS กว้างกว่าขอบเขตที่ DiveZap ใช้ ตัวแอปควบคุมเฉพาะแถบเลื่อนแนวตั้งของหน้า Safari ที่อยู่ด้านหน้า การเลื่อนไม่อ่านเนื้อหาหรือ URL ของเว็บ ปิดสิทธิ์ได้ที่ **System Settings → Privacy & Security → Accessibility** แอปลงนามแบบ ad hoc สำหรับใช้ในเครื่อง หลังสร้างใหม่อาจต้องเพิ่มสิทธิ์อีกครั้ง
- ลงทะเบียนเฉพาะคีย์ลัดพูดและหยุด ไม่ดักฟังปุ่มอื่น ไม่บันทึกหน้าจอ ขอไมค์เมื่อเริ่มตั้งค่าเสียงเท่านั้น ปิดสิทธิ์ได้ที่ **System Settings → Privacy & Security → Microphone**
- เสียงอยู่ในหน่วยความจำระหว่างประมวลผล ไม่มีการเขียนไฟล์เสียงจากไมค์หรือส่งเสียงไปเซิร์ฟเวอร์ เมื่อเริ่มฟังใน Safari แอปจะตรวจเป้าหมายการเลื่อนผ่าน Accessibility หากมีสิทธิ์ และจะตรวจซ้ำก่อนเลื่อน
- [Services ของ macOS](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/properties.html) ให้ Safari ส่งข้อความที่เลือกมาโดยตรง ไม่อ่านคลิปบอร์ดหลัก ไม่ใช้ข้อความจากเว็บเป็นคำสั่ง ไม่อ่านข้อความจากภาพหรือ canvas
- แอปสร้าง RTF จากตัวอักษรล้วนเพื่อให้ข้อความที่คล้าย HTML ยังแสดงตามตัวอักษร ส่งผ่าน [NSPerformService](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/using.html) ไปยังบริการสร้างเอกสารใหม่หนึ่งครั้ง ไม่จำลองการกดวางหรือแก้เอกสารเดิม บอร์ดชั่วคราวแยกแต่ละงานจะถูกคืนหลัง 30 วินาทีหรือเมื่อออกจากแอปตามปกติ
- สถานะส่งสำเร็จหมายถึงส่งคำขอให้ระบบแล้ว แอปไม่ได้อ่านเอกสารกลับระหว่างใช้งานจริง ถ้า TextEdit แสดงข้อผิดพลาด ให้ตรวจหน้าต่างก่อนลองใหม่

## Tests

`make test` runs parser, command runner, transfer, encoding, audio conversion and voice cancellation tests without accessing the microphone or other apps.

- `make live-shortcuts` with DiveZap closed checks registration, conflicts, repeated presses, release, Stop and teardown with in-process Carbon events.
- `make voice-benchmark` and `make voice-benchmark VOICE_MODEL=turbo` use macOS Kanya and Samantha voices to generate 14 local WAV fixtures, then compare recognized commands against expected actions without executing them. Install the corresponding models first. The benchmark prints synthetic transcripts, load time, per-command latency and peak process RSS.

### Voice results on one Apple Silicon Mac

With network access denied to the test process, Small matched 9 of 11 supported synthetic commands and rejected all 3 unsupported ones. Two Thai sentences containing TextEdit were misheard. `Open TextEdit` and `Copy to TextEdit` worked in English. Model load took 41 s, first decoding took 1.10 s, median decoding for the remaining 13 clips took 1.12 s and peak test process RSS was 268 MiB. These figures exclude the microphone, app actions and separate system processes.

On the original ten clips before adding vocabulary hints and speech normalization fixes, Small matched 3/10 and Turbo matched 4/10. Cold loads took about 47 s and 271 s respectively. With the changes, Small matched 8/10. A second Turbo run was stopped due to low disk space. Small is the provisional default. This is a development set used for tuning. Live Thai speakers and microphone input still need evaluation.

### Safari and TextEdit

The two opt-in tests below use a local HTML fixture and require Accessibility access for the test runner. Use a test Mac, leave the fixture in front and avoid switching windows or copying text during the run.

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
