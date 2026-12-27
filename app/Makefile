binary = .build/Articulator
sources = $(wildcard Sources/Articulator/*.swift)

.PHONY: run verify
run: $(binary)
	$(binary)

verify: $(binary)
	$(binary) --verify

$(binary): $(sources) Makefile
	mkdir -p .build
	xcrun swiftc -swift-version 6 -O $(sources) -o $@
