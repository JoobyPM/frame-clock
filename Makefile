PROJECT := FrameClock.xcodeproj
SCHEME := FrameClock
SOURCES := FrameClock FrameClockTests FrameClockUITests
IPAD := platform=iOS Simulator,name=iPad (A16)
IPHONE := platform=iOS Simulator,name=iPhone 18 Pro
BUILD_DIR := build
RESULT_BUNDLE := $(BUILD_DIR)/Test.xcresult
MIN_LINE_COVERAGE := 0.8

# The App Store requires screenshots at the 13-inch iPad size.
IPAD_STORE := platform=iOS Simulator,name=iPad Pro 13-inch (M5)
SCREENSHOT_SCHEME := StoreScreenshots
SCREENSHOT_BUNDLE := $(BUILD_DIR)/Screenshots.xcresult
SCREENSHOT_EXPORT := $(BUILD_DIR)/screenshots
SCREENSHOT_DIR := AppStore/screenshots

ARCHIVE := $(BUILD_DIR)/FrameClock.xcarchive
EXPORT_OPTIONS := Configuration/ExportOptions.plist

.PHONY: fmt lint test coverage check screenshots archive upload

fmt:
	swift format --in-place --recursive --parallel $(SOURCES)

lint:
	swift format lint --strict --recursive --parallel $(SOURCES)

test:
	rm -rf $(RESULT_BUNDLE)
	xcodebuild test -quiet \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-destination '$(IPAD)' \
		-destination '$(IPHONE)' \
		-derivedDataPath $(BUILD_DIR)/DerivedData \
		-resultBundlePath $(RESULT_BUNDLE)

coverage: test
	xcrun xccov view --report --only-targets --json $(RESULT_BUNDLE) \
		| jq --exit-status --argjson min $(MIN_LINE_COVERAGE) \
			'.[] | select(.name == "$(SCHEME).app") | .lineCoverage | ., . >= $$min'

check: lint coverage

# Each attachment is named "<shot>_0_<uuid>.png"; it is filed as <device>/<shot>.png. The old
# pictures are deleted first, so that a shot that was renamed or dropped does not stay behind.
screenshots:
	rm -rf $(SCREENSHOT_BUNDLE) $(SCREENSHOT_EXPORT) $(SCREENSHOT_DIR)
	xcodebuild test -quiet \
		-project $(PROJECT) \
		-scheme $(SCREENSHOT_SCHEME) \
		-destination '$(IPAD_STORE)' \
		-destination '$(IPHONE)' \
		-derivedDataPath $(BUILD_DIR)/DerivedData \
		-resultBundlePath $(SCREENSHOT_BUNDLE)
	xcrun xcresulttool export attachments \
		--path $(SCREENSHOT_BUNDLE) --output-path $(SCREENSHOT_EXPORT)
	jq --raw-output '.[].attachments[] | [ \
			.exportedFileName, \
			(.deviceName | ascii_downcase | gsub("[^a-z0-9]+"; "-") | sub("-$$"; "")), \
			(.suggestedHumanReadableName | split("_0_")[0]) \
		] | join("|")' $(SCREENSHOT_EXPORT)/manifest.json \
		| while IFS='|' read -r file device shot; do \
			mkdir -p "$(SCREENSHOT_DIR)/$$device" \
				&& cp "$(SCREENSHOT_EXPORT)/$$file" "$(SCREENSHOT_DIR)/$$device/$$shot.png"; \
		done

archive:
	rm -rf $(ARCHIVE)
	xcodebuild archive -quiet \
		-project $(PROJECT) \
		-scheme $(SCHEME) \
		-configuration Release \
		-destination 'generic/platform=iOS' \
		-archivePath $(ARCHIVE) \
		-derivedDataPath $(BUILD_DIR)/DerivedData \
		-allowProvisioningUpdates

# Sends the archive to App Store Connect, where it appears under TestFlight. Xcode must be
# signed in to the team in Configuration/Project.xcconfig. App Store Connect refuses a build
# number it has already seen, so raise CURRENT_PROJECT_VERSION before every upload.
upload: archive
	xcodebuild -exportArchive \
		-archivePath $(ARCHIVE) \
		-exportOptionsPlist $(EXPORT_OPTIONS) \
		-exportPath $(BUILD_DIR)/Export \
		-allowProvisioningUpdates
