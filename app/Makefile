.DEFAULT_GOAL := run
bundle = .build/DerivedData/Build/Products/Release/Articulator.app
binary = $(bundle)/Contents/MacOS/Articulator
build = xcodebuild -quiet -project Articulator.xcodeproj -scheme Articulator -destination 'platform=macOS' -derivedDataPath .build/DerivedData
ifneq ($(wildcard /Applications/Xcode.app/Contents/Developer),)
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer
endif

.PHONY: run verify capture ui toolchain release project benchmark word-smoke clarity-smoke phrase-smoke
phrase-smoke:
	mkdir -p .build
	xcrun swiftc -swift-version 6 Sources/Articulator/Words.swift Checks/PhraseSmoke.swift -o .build/phrase-smoke
	.build/phrase-smoke

clarity-smoke:
	python3 lexicon.py
	xcrun swiftc -swift-version 6 Sources/Articulator/Words.swift Sources/Articulator/Rewrite.swift Checks/ClaritySmoke.swift -o .build/clarity-smoke
	.build/clarity-smoke

word-smoke:
	python3 lexicon.py
	xcrun swiftc -swift-version 6 Sources/Articulator/Words.swift Checks/WordSmoke.swift -o .build/word-smoke
	.build/word-smoke

run: release
	open $(bundle)

verify: release
	$(binary) --verify

capture: release
	$(binary) --verify --capture

benchmark: release
	python3 benchmark.py $(binary)

toolchain:
	xcodebuild -version
	xcodebuild -checkFirstLaunchStatus
	xcrun --find xctrace
	xcrun xctrace list templates
	xcodegen --version

project:
	python3 lexicon.py
	xcodegen generate

ui: project
	$(build) test

release: project
	$(build) -configuration Release build
