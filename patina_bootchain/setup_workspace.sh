#!/usr/bin/env bash
# Creates ./workspace, the directory the unmodified CIX build_and_package.sh is run from.
#
# The CIX script expects edk2, edk2-platforms and edk2-non-osi next to each other with its build tools below them.
# This repository keeps those packages in ../common under different names, so the workspace maps them with symlinks
# rather than editing the CIX script.  Nothing in the submodules is modified by this script.
#
# SPDX-License-Identifier: MIT
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMMON_DIR="$(cd "${SCRIPT_DIR}/../common" && pwd)"
WORKSPACE_DIR="${SCRIPT_DIR}/workspace"

# Output of 'cargo build --release' in patina_core, linked into the workspace for the FDF to find
PATINA_CORE_EFI="${SCRIPT_DIR}/patina_core/target/aarch64-unknown-uefi/release/o6_patina_core.efi"

mkdir -p "${WORKSPACE_DIR}/tools/gcc"
cd "${WORKSPACE_DIR}"

# CIX package layout.  The CIX build resolves paths such as $(WORKSPACE)/../edk2-platforms physically, so edk2 must be
# a real directory sitting next to the other packages, a symlink to ../common/edk2 would put '..' in the wrong place.
# Link the contents of the submodule into it instead.
if [[ -L edk2 ]]; then
    rm edk2
fi
mkdir -p edk2
for entry in "${COMMON_DIR}/edk2"/*; do
    ln -sfn "${entry}" "edk2/${entry##*/}"
done
ln -sfn "${COMMON_DIR}/edk2-platforms" edk2-platforms
ln -sfn "${COMMON_DIR}/edk2-non-osi" edk2-non-osi

# The Patina DXE core binary and the always-TRUE dependency expression the FDF refers to.  The CIX script adds an
# edk2-project directory to the package path when it exists, which lets the FDF find these without copying anything
# into the submodules.  TRUE is opcode 0x06 followed by END, opcode 0x08.
mkdir -p edk2-project/Patina
ln -sfn "${PATINA_CORE_EFI}" edk2-project/Patina/o6_patina_core.efi
printf '\x06\x08' > edk2-project/Patina/True.depex
if [[ ! -e edk2-project/Patina/o6_patina_core.efi ]]; then
    echo "warning: ${PATINA_CORE_EFI} not built yet, run 'cargo build --release' in patina_core before building." >&2
fi

# The GNU cross compiler is not provided here.  Install the one CIX advertises into tools/gcc as described in the CIX
# BIOS instructions.  An aarch64 host uses its native gcc, which the CIX script selects by itself.

# The CIX script builds ACPICA from source when this directory is missing, use the installed iasl instead
if ! command -v iasl >/dev/null; then
    echo "error: iasl not found, install acpica-tools." >&2
    exit 1
fi
mkdir -p tools/acpica/generate/unix/bin
ln -sf "$(command -v iasl)" tools/acpica/generate/unix/bin/iasl

echo "Workspace ready: ${WORKSPACE_DIR}"
