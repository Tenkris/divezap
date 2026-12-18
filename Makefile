SHELL := /bin/sh
BUILD ?= .build
APP ?= $(BUILD)/DiveZap.app
SWIFTC := xcrun swiftc -swift-version 6 -module-cache-path "$(BUILD)/Modules"
.PHONY: all test live live-scroll bundle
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

bundle: | $(BUILD)
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	plutil -lint Info.plist
	cp Info.plist "$(APP)/Contents/Info.plist"
	cp Tests/Safari.html "$(APP)/Contents/Resources/Safari.html"
	$(SWIFTC) -O -parse-as-library Sources/*.swift -o "$(APP)/Contents/MacOS/DiveZap"
	codesign --force --sign - "$(APP)"
	codesign --verify --strict "$(APP)"

live: | $(BUILD)
	$(SWIFTC) Tests/MenuLive.swift -o "$(BUILD)/MenuLive"
	"$(BUILD)/MenuLive"
	$(SWIFTC) Tests/SafariLive.swift -o "$(BUILD)/SafariLive"
	"$(BUILD)/SafariLive" 10 --typed

live-scroll: | $(BUILD)
	$(SWIFTC) $(filter-out Sources/DiveZap.swift,$(wildcard Sources/*.swift)) Tests/ScrollLive.swift -o "$(BUILD)/ScrollLive"
	"$(BUILD)/ScrollLive"
