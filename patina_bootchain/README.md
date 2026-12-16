# ODP Platform — Patina Bootchain

This directory is a training module showing the changes necessary to add the [Patina](https://github.com/OpenDevicePartnership/patina) Rust DXE core to the unmodified CIX reference code.  It follows the guidelines provided in the [Patina documentation](https://opendevicepartnership.github.io/patina/) and implements only the necessary items to allow the CIX code as provided to boot.

The [odp_bootchain](../odp_bootchain/README.md) project also contains a Patina DXE core, but includes numerous other changes making it difficult to see what changes are needed to enable Patina as a baseline.

## Quick Start

For this experiment, it is suggested to follow the instructions from the [CIX BIOS](https://github.com/cixtech/bios) build.  The readme will walk through how to setup the environment and build normally.  Once that is working, the following steps can be followed:

```bash
# 1. Copy the Patina override files on top of the CIX submodules in ../common
bash patina_bootchain/apply_override.sh

# 2. Build the Patina DXE core with Rust (the toolchain is selected by rust-toolchain.toml)
(cd patina_bootchain/patina_core && cargo build --release --locked)

# 3. Create the workspace the original CIX build script expects
bash patina_bootchain/setup_workspace.sh

# 4. Run the original, unmodified CIX build script for the Orion O6
cd patina_bootchain/workspace
./edk2-non-osi/Platform/CIX/Sky1/PackageTool/build_and_package.sh O6
```

The flash image is `patina_bootchain/workspace/output/cix_flash_all.bin` and the UEFI image alone is `SKY1_BL33_UEFI.fd`.  Flash it as described in [SPI-NOR Flashing](../odp_bootchain/README.md#spi-nor-flashing).  Patina logs to the same UART3 serial console the CIX firmware uses (see [Serial Debug Logs](../odp_bootchain/README.md#serial-debug-logs)), expect lines starting with `[Patina INFO]`, the first being `Patina DXE Core entry`.

There is no build option to select between modified and unmodified code.  The override folders mirror `common/`, so step 1 is just a copy (`cp -r patina_bootchain/override/. common/`, which `apply_override.sh` runs after checking the submodule commits).  To see exactly what changed, run `git diff` inside `common/edk2-platforms` and `common/edk2-non-osi` after copying, or compare a file in `override/` with its twin in `common/` in your diff tool of choice.  To build the original CIX code, run `git restore .` in `common/edk2-platforms` and `common/edk2-non-osi`, which also discards any other edits to tracked files there.  The CIX build also rewrites two tracked files in `common/edk2-platforms/Platform/Radxa/Orion/O6/pm_config/`, which is unrelated to this module.

The CIX script builds a RELEASE image, so EDK II `DEBUG()` output is compiled out.  Patina logging is independent and stays on at `Info` level.

## Contents

| Path | Purpose |
| --- | --- |
| `apply_override.sh` | Copies `override/` on top of `../common` after checking each submodule is at the commit the files were written for.  Safe to repeat. |
| `setup_workspace.sh` | Creates `workspace/`, the layout `build_and_package.sh` expects. |
| `patina_core/` | Rust crate that builds the Patina DXE core: `src/main.rs` is the entire platform-specific code. |
| `override/` | Complete replacement files, laid out exactly like `../common`.  Anything here overwrites the same path in the matching submodule. |
| `override/edk2-platforms/` | Modified copies of the CIX files, see below. |
| `override/edk2-non-osi/` | The pre-patched LCD driver binary. |
| `workspace/` | Generated, git ignored.  Holds the CIX build output. |

## What Changes and Why

Every change below is needed by Patina.

### 1. The Rust DXE core (`patina_core`)

Patina is a library crate, so a platform provides a tiny binary that picks its components and tells it where the hardware is.  [`main.rs`](./patina_core/src/main.rs) supplies the GIC distributor and redistributor addresses and a UART logger, and calls `Core::entry_point` with the HOB list it is handed.  The UART is UART3 (`0x040E0000`), the port the CIX firmware logs to when `DEBUG_ON_UART3` is `TRUE`, which is the O6 default.  Patina and EDK II therefore share one console.

The crate pins Patina `21.0.3` exactly (with a committed `Cargo.lock`) and Rust `nightly-2025-09-19`, the combination used by the ODP bootchain.  The binary is about 1 MB.

### 2. Swap the DXE core (`Sky1Common.fdf.inc`)

The C `DxeMain.inf` is replaced by a `FILE DXE_CORE` entry that embeds the Rust binary.  Its GUID must be `23C9322F-2AF2-476A-BC4C-26BC88266C71`, Patina's `DXE_CORE_ID`, because Patina finds the memory allocation HOB the DXE IPL created for it by that GUID.  Patina also provides the CPU architectural protocol and the GIC itself, so `CpuDxe` and `ArmGicDxe` are removed.  `TimerDxe` stays.

The file name in the FDF is relative to the package path.  `setup_workspace.sh` links the binary into `workspace/edk2-project/Patina/`, a directory the CIX script already adds to the package path when it exists, so nothing is copied into a submodule.

### 3. Replace the APRIORI list (`O6.fdf`, `Sky1Common.fdf.inc`)

The EDK II core dispatches the drivers in the `APRIORI DXE` list first and in order, no matter what their dependency expressions say.  Patina does not read the APRIORI file.  The workaround is to give each of those drivers a dependency expression of just `TRUE` and list them first in the firmware volume, in the original order.  Patina's first dispatch pass then loads them before anything else, in that order.

- Four rules (`COMPILE_TRUE_DEPEX` and `BINARY_TRUE_DEPEX` for `DXE_DRIVER` and `DXE_RUNTIME_DRIVER`) take the dependency expression from `Patina/True.depex` instead of the build.  The prebuilt CIX binary drivers need their own rule because their file comes from `|.efi`.
- `O6.fdf` lists the former APRIORI drivers with `INF RuleOverride = ...` where the APRIORI block was.  The `!if` conditions are unchanged.
- A driver can only be in a firmware volume once (`GenFv` fails with a duplicate file GUID), so those same drivers are removed from the shared `Sky1Common.fdf.inc` files that listed them a second time.
- `True.depex` is two bytes, the `TRUE` opcode `0x06` and `END` opcode `0x08`.  `setup_workspace.sh` writes it.

This is a stop-gap until each driver's real dependency expression can be trusted.

### 4. Memory map as HOBs (`ArmPlatformLibMem.c`)

Patina builds its page tables from the HOB list and needs a cache attribute for every region, which only the version 2 resource descriptor HOB carries.  The EDK II core ignores that HOB type.  [`ArmPlatformLibMem.c`](./override/edk2-platforms/Platform/CIX/Sky1/Library/PlatformLib/ArmPlatformLibMem.c) replaces the CIX file and publishes a v2 HOB for each region of the CIX virtual memory map:

| Region | Type | Cache attribute |
| --- | --- | --- |
| `0x1000` up to the start of DRAM | MMIO | Uncached (the first page stays unmapped to catch NULL accesses) |
| Reserved secure memory | System memory | Write combining |
| Reserved shared non-secure memory | System memory | Write combining |
| UEFI image in RAM (`PcdFdBaseAddress`) | System memory | Write back |
| Frame buffer | Reserved | Write combining |
| System RAM | System memory | Write back |
| End of DRAM up to `PcdDramHighSpaceBase` | MMIO | Uncached |
| High DRAM (when the memory configuration reports it) | System memory | Write back |

The file is a rewrite of the CIX file.  It is the ODP file, which carries the fix that sizes system RAM from `mSystemMemoryEnd` instead of the PCDs.

### 5. Flash driver (`NorFlashStmmRuntimeDxe.c`)

The driver declares the flash as MMIO with `AddMemorySpace`.  The HOBs above already declare it, so Patina rejects the second declaration.  The call is removed.

### 6. Display driver binary (`LcdGraphicsOutputDxe.efi`)

The CIX binary-only `LcdGraphicsOutputDxe.efi` calls `LocateProtocol` with the constant `0x10` as the output pointer, which writes to address `0x10`.  Page 0 is mapped in the EDK II core so it goes unnoticed, Patina unmaps it and takes a data abort.  The [updated binary](./override/edk2-non-osi/Silicon/CIX/Sky1/Drivers/LcdGraphicsOutputDxe/LcdGraphicsOutputDxe.efi) changes one instruction at file offset `0x3924` (`mov x2, #0x10` to `add x2, sp, #0xb8`, bytes `020280d2` to `e2e30291`) so the unused result goes to a stack slot.  `apply_override.sh` copies this pre-patched binary into the CIX submodule without modifying it.  It is byte for byte the binary `odp_bootchain` ships, and [its README](../odp_bootchain/modules/uefi/platform/OVERRIDE/Silicon/CIX/Sky1/Drivers/LcdGraphicsOutputDxe/README.md) has the full analysis.

## The Build Workspace

`build_and_package.sh` assumes `edk2`, `edk2-platforms` and `edk2-non-osi` are next to each other in the current directory, with its tools below them.  Here they live in `../common` under different names, and the CIX build resolves paths such as `$(WORKSPACE)/../edk2-platforms` physically, so a symlink to `common/edk2` would put `..` in the wrong place.  `setup_workspace.sh` therefore makes `edk2` a real directory of links into the submodule and links the other two packages next to it, which lets the CIX script run unmodified.  It also links the installed `iasl` where the script looks for ACPICA, instead of building it from source.

The module does not change the build environment.  Use the compiler and host tools the [CIX BIOS](https://github.com/cixtech/bios) instructions advertise (the GNU toolchain goes in `workspace/tools/gcc`).  Newer compilers than CIX's can fail on the unmodified CIX source, and no workarounds for that are included.

## What Is Deliberately Left Out

Compared with `odp_bootchain` the following are not needed to boot Patina and are left out: the condensed DSC/FDF files, the secure services module, the quiet release logging profile, the Rust unit tests, and other ODP platform edits (the `MSFTThermal` ACPI table, the NOR flash size and TPL changes in `NorFlashStmmRuntimeDxe`, and the debug mode PCD removal in `PlatformLib`).

Patina requires that `ConnectController` is called for handles a driver creates during its entry point.  The ODP bootchain boots without driver changes for this, so none are made here.  If a driver is added that installs a protocol such as Block I/O in its entry point and it is not found by the boot manager, that requirement is where to look.

## Verification Status

The overrides were built from a clean tree on an aarch64 WSL (Ubuntu) host with GCC 15, and the firmware built and produced `cix_flash_all.bin`.  That build also carried three GCC 15 compatibility fixes (`-std=gnu11` in `O6.dsc`, a header guard in `RadxaSetupVar.h` and `int main` in `MemConfigBinTool.c`) that have since been removed on purpose, so **the current override set has not been built**.  Without them the unmodified CIX source is expected to fail with GCC 15, and is expected to build with the GCC version CIX advertises, which has not been tried.  The Rust core passes `cargo fmt --check` and `clippy -D warnings`.  In the earlier build the resulting firmware volume was compared with a build of the unmodified CIX code: the only differences were the Patina core added and `DxeMain`, `CpuDxe` and `ArmGicDxe` removed, and the former APRIORI drivers first, in order, each with a `TRUE` dependency expression.

The compressed volume used about 1.8 MiB of the 0x1F0000 byte UEFI image, leaving roughly 148 KiB.  Adding drivers or enabling Patina features will need room found elsewhere.

The image has not been booted on hardware.
