PROJECT := FrameClock.xcodeproj
SCHEME := FrameClock
SOURCES := FrameClock FrameClockTests
IPAD := platform=iOS Simulator,name=iPad (A16)
IPHONE := platform=iOS Simulator,name=iPhone 18 Pro
BUILD_DIR := build
RESULT_BUNDLE := $(BUILD_DIR)/Test.xcresult
MIN_LINE_COVERAGE := 0.8

.PHONY: fmt lint test coverage check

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
