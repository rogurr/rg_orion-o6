#!/usr/bin/env bash
# Applies (or reverts) the changes that add the Patina DXE core to the CIX reference code in ../common.
#
# Usage: patch_submodules.sh [apply|revert]      (default: apply)
#
# The script is safe to run repeatedly.  'revert' undoes only what 'apply' did.  To build the unmodified CIX code
# without this script, run 'git checkout -- .' in the submodules.
#
# SPDX-License-Identifier: MIT
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_DIR="$(cd "${SCRIPT_DIR}/../common" && pwd)"

PLATFORMS_DIR="${COMMON_DIR}/cix-edk2-platforms"
NON_OSI_DIR="${COMMON_DIR}/cix-edk2-non-osi"

# The submodule commits these changes were written against
PLATFORMS_COMMIT=e5cb70f632756654672c66e0c2628d501feffa2c
NON_OSI_COMMIT=e725a1d3fed47cdc7656d1cb4d77120951ce2eb5

# Text edits to existing CIX files, applied with git
PLATFORMS_PATCH="${SCRIPT_DIR}/patches/cix-edk2-platforms.patch"

# Files copied over, or into, the CIX submodule at the same relative path
PLATFORMS_FILES="${SCRIPT_DIR}/files/cix-edk2-platforms"

# CIX binary-only driver that writes through a NULL based pointer, which Patina faults on.  See the README.
LCD_DRIVER="Silicon/CIX/Sky1/Drivers/LcdGraphicsOutputDxe/LcdGraphicsOutputDxe.efi"
LCD_PATCH_OFFSET=$((0x3924))
LCD_ORIGINAL_BYTES="020280d2"   # mov  x2, #0x10
LCD_PATCHED_BYTES="e2e30291"    # add  x2, sp, #0xb8

# Run git inside a submodule, tolerating a checkout owned by a different user such as inside a container
git_in() {
    local dir="$1"
    shift
    git -c safe.directory="${dir}" -C "${dir}" "$@"
}

require_commit() {
    local dir="$1" expected="$2" actual
    actual="$(git_in "${dir}" rev-parse HEAD)"
    if [[ "${actual}" != "${expected}" ]]; then
        echo "error: ${dir} is at ${actual}, expected ${expected}." >&2
        exit 1
    fi
}

# Applies a patch file unless it is already applied, and fails if it conflicts
apply_patch() {
    local dir="$1" patch="$2"
    if git_in "${dir}" apply --check "${patch}" 2>/dev/null; then
        echo "Applying ${patch##*/}"
        git_in "${dir}" apply "${patch}"
    elif git_in "${dir}" apply --reverse --check "${patch}" 2>/dev/null; then
        echo "${patch##*/} already applied"
    else
        echo "error: ${patch##*/} does not apply cleanly, check for conflicts." >&2
        exit 1
    fi
}

revert_patch() {
    local dir="$1" patch="$2"
    if git_in "${dir}" apply --reverse --check "${patch}" 2>/dev/null; then
        echo "Reverting ${patch##*/}"
        git_in "${dir}" apply --reverse "${patch}"
    else
        echo "${patch##*/} not applied"
    fi
}

# Patches the NULL pointer write out of the CIX LcdGraphicsOutputDxe.efi, refusing to touch a different binary
patch_lcd_driver() {
    python3 - "${NON_OSI_DIR}/${LCD_DRIVER}" "${LCD_PATCH_OFFSET}" "${LCD_ORIGINAL_BYTES}" "${LCD_PATCHED_BYTES}" <<'EOF'
import sys

path, offset = sys.argv[1], int(sys.argv[2])
original, patched = bytes.fromhex(sys.argv[3]), bytes.fromhex(sys.argv[4])

with open(path, "r+b") as image:
    image.seek(offset)
    current = image.read(len(original))
    if current == patched:
        print("LcdGraphicsOutputDxe.efi already patched")
    elif current == original:
        image.seek(offset)
        image.write(patched)
        print("Patched LcdGraphicsOutputDxe.efi")
    else:
        sys.exit(f"error: unexpected bytes {current.hex()} at {offset:#x} in {path}")
EOF
}

apply_all() {
    require_commit "${PLATFORMS_DIR}" "${PLATFORMS_COMMIT}"
    require_commit "${NON_OSI_DIR}" "${NON_OSI_COMMIT}"

    apply_patch "${PLATFORMS_DIR}" "${PLATFORMS_PATCH}"

    # Copy the files that replace or add to the CIX code
    (cd "${PLATFORMS_FILES}" && find . -type f -print) | while read -r file; do
        echo "Copying ${file#./}"
        mkdir -p "${PLATFORMS_DIR}/$(dirname "${file}")"
        cp -f "${PLATFORMS_FILES}/${file}" "${PLATFORMS_DIR}/${file}"
    done

    patch_lcd_driver
}

revert_all() {
    revert_patch "${PLATFORMS_DIR}" "${PLATFORMS_PATCH}"

    # Files that exist in CIX are restored, files added by this module are deleted
    (cd "${PLATFORMS_FILES}" && find . -type f -print) | while read -r file; do
        file="${file#./}"
        if git_in "${PLATFORMS_DIR}" ls-files --error-unmatch "${file}" >/dev/null 2>&1; then
            echo "Restoring ${file}"
            git_in "${PLATFORMS_DIR}" checkout -- "${file}"
        else
            echo "Removing ${file}"
            rm -f "${PLATFORMS_DIR}/${file}"
        fi
    done

    echo "Restoring ${LCD_DRIVER}"
    git_in "${NON_OSI_DIR}" checkout -- "${LCD_DRIVER}"
}

case "${1:-apply}" in
    apply)  apply_all ;;
    revert) revert_all ;;
    *)
        echo "Usage: ${0##*/} [apply|revert]" >&2
        exit 1
        ;;
esac
