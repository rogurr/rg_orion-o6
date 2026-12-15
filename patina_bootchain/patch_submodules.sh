#!/usr/bin/env bash
# Applies the changes that add the Patina DXE core to the CIX reference code in ../common.
#
# Usage: patch_submodules.sh
#
# The script is safe to run repeatedly.
#
# SPDX-License-Identifier: MIT
#

set -euo pipefail

# General defines
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_DIR="$(cd "${SCRIPT_DIR}/../common" && pwd)"
PLATFORMS_DIR="${COMMON_DIR}/cix-edk2-platforms"
NON_OSI_DIR="${COMMON_DIR}/cix-edk2-non-osi"

# The submodule commits these changes were written against
PLATFORMS_COMMIT=e5cb70f632756654672c66e0c2628d501feffa2c
NON_OSI_COMMIT=e725a1d3fed47cdc7656d1cb4d77120951ce2eb5

# Text edits to existing CIX files, applied with git
PLATFORMS_PATCH="${SCRIPT_DIR}/override/cix-edk2-platforms.patch"

# Files copied over, or into, the CIX submodules at the same relative path
PLATFORMS_FILES="${SCRIPT_DIR}/override/cix-edk2-platforms"
NON_OSI_FILES="${SCRIPT_DIR}/override/cix-edk2-non-osi"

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

# Copy the files that replace or add to the CIX code
copy_files() {
    local dir="$1" files="$2"
    (cd "${files}" && find . -type f -print) | while read -r file; do
        echo "Copying ${file#./}"
        mkdir -p "${dir}/$(dirname "${file}")"
        cp -f "${files}/${file}" "${dir}/${file}"
    done
}

# Perform patching and file copying for the CIX submodules
require_commit "${PLATFORMS_DIR}" "${PLATFORMS_COMMIT}"
require_commit "${NON_OSI_DIR}" "${NON_OSI_COMMIT}"
apply_patch "${PLATFORMS_DIR}" "${PLATFORMS_PATCH}"
copy_files "${PLATFORMS_DIR}" "${PLATFORMS_FILES}"
copy_files "${NON_OSI_DIR}" "${NON_OSI_FILES}"
