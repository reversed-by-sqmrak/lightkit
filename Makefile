# the ios build goes through meow (`make ipa`), this file only names the canonical entries.
# host verification compares the built binary with the reference objective-c metadata

MEOW   ?= meow
PYTHON ?= python3
# the metadata test needs otool from the theos toolchain
# the metadata and string checks need the toolchain otool. the same order as the build: an
# explicit override, then the theos tree, then what `meow doctor` finds
TC     ?= $(or $(LIGHTKIT_TC),$(if $(THEOS),$(THEOS)/toolchain/linux/iphone/bin),$(shell $(MEOW) doctor 2>/dev/null | awk '$$2 == "toolchain" { print $$3 }'))
VERIFY ?= $(firstword $(wildcard tests/verify_metadata.py scripts/verify_metadata.py))
STRINGS ?= $(firstword $(wildcard tests/check_strings.py scripts/check_strings.py))

.PHONY: ipa verify test clean

ipa:
	$(MEOW) build ipa

# each slice carries its own metadata, so the fixture is checked once per architecture.
# the binary is build/fat/LightKit, written by `make ipa`
verify test:
	@test -f build/fat/LightKit || { echo "build/fat/LightKit is missing, run make ipa first" >&2; exit 1; }
	@test -n "$(VERIFY)" || { echo "missing tests/verify_metadata.py, it compares the built binary with tests/reference-metadata.json" >&2; exit 1; }
	LIGHTKIT_TC="$(TC)" $(PYTHON) $(VERIFY)
	LIGHTKIT_TC="$(TC)" $(PYTHON) $(VERIFY) --arch arm64
	@test -n "$(STRINGS)" || { echo "missing tests/check_strings.py" >&2; exit 1; }
	LIGHTKIT_TC="$(TC)" $(PYTHON) $(STRINGS)
	LIGHTKIT_TC="$(TC)" $(PYTHON) $(STRINGS) --arch arm64

# meow removes only the engine binaries it declared, the rest of the imported tree stays
clean:
	$(MEOW) clean
	rm -rf build/engine