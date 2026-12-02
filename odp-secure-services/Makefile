# Radxa Secure Services Build file
#
# SPDX-License-Identifier: MIT
#

override PROJECT_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
override BUILD_DIR := $(PROJECT_DIR)/build
override CARGO_TARGET_DIR := $(BUILD_DIR)/cargo-target

EC_RUST_BIN := $(BUILD_DIR)/orion-o6-ec-sp.bin
EC_RUST_DTS := $(BUILD_DIR)/orion-o6-ec-sp.dts
EC_SECURE_DTS := $(PROJECT_DIR)/platform/linker/orion-o6-ec-sp.dts

# Optional cargo features (e.g. test-bypass-locality-check for e2e tests)
CARGO_FEATURES ?=

# Cargo profile to build with (release or coverage)
CARGO_PROFILE ?= release

all: $(EC_RUST_BIN) $(EC_RUST_DTS)

# ------------------------------------------------------------
# Check and install cargo-binutils if needed
# ------------------------------------------------------------
.PHONY: check-cargo-binutils
check-cargo-binutils:
	@command -v cargo-objcopy >/dev/null 2>&1 || \
	(echo "Installing cargo-binutils..." && cargo install cargo-binutils)
	@rustup target list | grep -q "aarch64-unknown-none (installed)" || \
	(echo "Installing aarch64-unknown-none target..." && rustup target add aarch64-unknown-none)
	@rustup component list | grep -q "llvm-tools.*installed" || \
	(echo "Installing llvm-tools component..." && rustup component add llvm-tools)

# ------------------------------------------------------------
# Build Secure EC Service
# ------------------------------------------------------------
$(EC_RUST_BIN): $(EC_RUST_DTS) check-cargo-binutils
	cd "$(PROJECT_DIR)/platform" && \
	CARGO_TARGET_DIR="$(CARGO_TARGET_DIR)" cargo objcopy --target=aarch64-unknown-none --profile $(CARGO_PROFILE) $(if $(CARGO_FEATURES),--features=$(CARGO_FEATURES),) -- -O binary "$(EC_RUST_BIN)"

# ------------------------------------------------------------
# Copy DTS file to build directory
# ------------------------------------------------------------
$(EC_RUST_DTS): $(EC_SECURE_DTS)
	mkdir -p "$(BUILD_DIR)"
	cp "$(EC_SECURE_DTS)" "$(EC_RUST_DTS)"

clean:
	rm -rf "$(BUILD_DIR)"

.PHONY: all clean
