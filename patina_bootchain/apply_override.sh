#!/usr/bin/env bash
# Copies everything in ./override on top of the CIX reference code in ../common.
#
# The folders in ./override mirror the folders in ../common, so this script is only a safety check plus the single
# copy command shown at the bottom.  It is safe to run repeatedly.
#
# SPDX-License-Identifier: MIT
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_DIR="$(cd "${SCRIPT_DIR}/../common" && pwd)"

# The submodule commits the override files were written against
declare -A EXPECTED_COMMITS=(
    [edk2-platforms]=e5cb70f632756654672c66e0c2628d501feffa2c
    [edk2-non-osi]=e725a1d3fed47cdc7656d1cb4d77120951ce2eb5
)

for submodule in "${!EXPECTED_COMMITS[@]}"; do
    # Tolerate a checkout owned by a different user, such as inside a containe
    actual="$(git -c safe.directory="${COMMON_DIR}/${submodule}" -C "${COMMON_DIR}/${submodule}" rev-parse HEAD)"
    if [[ "${actual}" != "${EXPECTED_COMMITS[${submodule}]}" ]]; then
        echo "error: ${submodule} is at ${actual}, expected ${EXPECTED_COMMITS[${submodule}]}." >&2
        exit 1
    fi
done

cp -rv "${SCRIPT_DIR}/override/." "${COMMON_DIR}/"
