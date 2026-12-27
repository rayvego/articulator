binary = .build/Articulator
sources = $(wildcard Sources/Articulator/*.swift)
ifneq ($(wildcard /Applications/Xcode.app/Contents/Developer),)
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer
endif

.PHONY: run verify capture ui toolchain
run: $(binary)
	$(binary)

verify: $(binary)
	$(binary) --verify

capture: $(binary)
	$(binary) --verify --capture

toolchain:
	xcodebuild -version
	xcodebuild -checkFirstLaunchStatus
	xcrun --find xctrace
	xcrun xctrace list templates
	xcodegen --version

ui: toolchain
	xcodegen generate
	xcodebuild -project Articulator.xcodeproj -scheme Articulator -destination 'platform=macOS' -derivedDataPath .build/DerivedData test

$(binary): $(sources) Makefile
	mkdir -p .build
	xcrun swiftc -swift-version 6 -O $(sources) -o $@
