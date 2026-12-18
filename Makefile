SHELL := /bin/sh
BUILD ?= .build
APP ?= $(BUILD)/DiveZap.app
SWIFTC := xcrun swiftc -swift-version 6 -module-cache-path "$(BUILD)/Modules"
VOICE_MODEL ?= small
.PHONY: voice-setup voice-benchmark live-shortcuts all test live live-scroll bundle
all: bundle

$(BUILD):
	mkdir -p "$(BUILD)"

test: | $(BUILD)
	$(SWIFTC) Sources/LocalCommand.swift Tests/LocalCommandTests.swift -o "$(BUILD)/LocalCommandTests"
	"$(BUILD)/LocalCommandTests"
	$(SWIFTC) Sources/LocalCommand.swift Sources/CommandRunner.swift Tests/CommandRunnerTests.swift -o "$(BUILD)/CommandRunnerTests"
	"$(BUILD)/CommandRunnerTests"
	$(SWIFTC) Sources/LocalCommand.swift Sources/Transfer.swift Tests/TransferTests.swift -o "$(BUILD)/TransferTests"
	"$(BUILD)/TransferTests"
	$(SWIFTC) Sources/TextEditPayload.swift Tests/EncodingTests.swift -o "$(BUILD)/EncodingTests"
	"$(BUILD)/EncodingTests"
	$(SWIFTC) Sources/LocalCommand.swift Tests/SpokenCommandTests.swift -o "$(BUILD)/SpokenCommandTests"
	"$(BUILD)/SpokenCommandTests"
	$(SWIFTC) Sources/VoiceCapture.swift Tests/VoiceCaptureTests.swift -o "$(BUILD)/VoiceCaptureTests"
	"$(BUILD)/VoiceCaptureTests"
	$(SWIFTC) Sources/VoiceSession.swift Tests/VoiceSessionTests.swift -o "$(BUILD)/VoiceSessionTests"
	"$(BUILD)/VoiceSessionTests"

voice-setup:
	Scripts/install-voice.sh "$(VOICE_MODEL)"

voice-benchmark: | $(BUILD)
	Tests/generate-speech.sh "$(BUILD)/samples"
	VOICE_MODEL="$(VOICE_MODEL)" VOICE_SAMPLES="$(abspath $(BUILD))/samples" swift test -c release --filter benchmarkCommands

bundle: | $(BUILD)
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	plutil -lint Info.plist
	cp Info.plist "$(APP)/Contents/Info.plist"
	cp Tests/Safari.html "$(APP)/Contents/Resources/Safari.html"
	swift build -c release --product DiveZap
	cp .build/release/DiveZap "$(APP)/Contents/MacOS/DiveZap"
	cp .build/checkouts/argmax-oss-swift/LICENSE "$(APP)/Contents/Resources/WhisperKit-LICENSE"
	cp .build/checkouts/argmax-oss-swift/NOTICES "$(APP)/Contents/Resources/WhisperKit-NOTICES"
	codesign --force --sign - "$(APP)"
	codesign --verify --strict "$(APP)"

live: | $(BUILD)
	$(SWIFTC) Tests/MenuLive.swift -o "$(BUILD)/MenuLive"
	"$(BUILD)/MenuLive"
	$(SWIFTC) Tests/SafariLive.swift -o "$(BUILD)/SafariLive"
	"$(BUILD)/SafariLive" 10 --typed

live-scroll: | $(BUILD)
	$(SWIFTC) $(filter-out Sources/DiveZap.swift Sources/OfflineRecognizer.swift,$(wildcard Sources/*.swift)) Tests/ScrollLive.swift -o "$(BUILD)/ScrollLive"
	"$(BUILD)/ScrollLive"

live-shortcuts: | $(BUILD)
	$(SWIFTC) Sources/StopShortcut.swift Sources/VoiceShortcut.swift Tests/ShortcutsLive.swift -o "$(BUILD)/ShortcutsLive"
	"$(BUILD)/ShortcutsLive"
