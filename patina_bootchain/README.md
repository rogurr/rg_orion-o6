# ODP Platform — Patina Bootchain

This directory is a training module showing the changes necessary to add the [Patina](https://github.com/OpenDevicePartnership/patina) Rust DXE core to the unmodified CIX reference code.  It follows the guidelines provided in the [Patina documentation](https://opendevicepartnership.github.io/patina/) and implements only the necessary items to allow the CIX code as provided to boot.

The [odp_bootchain](../odp_bootchain/README.md) project also contains a Patina DXE core, but includes numerous other changes making it difficult to see what changes are needed to enable Patina as a baseline.

## Quick Start

The CIX reference code submodules in this repository's `common` directory use the same layout and naming scheme as the [CIX BIOS](https://github.com/cixtech/bios) repository.  To start, switch to that directory and follow the CIX instructions to compile the binary without modifications.  Once you have a build working, the following steps will patch the CIX code then a re-build will compile CIX code that includes the Patina DXE core.

In the same environment used to build the CIX code, perform the following steps to re-compile the CIX code to include the Patina DXE core.

1. Install the [Rust](https://rust-lang.org/tools/install/) toolchain.  The code uses toml files to dictate proper versioning, so just install the latest rustup toolchain.

2. Copy all files from the override folder on top of the files in the submodules to add the changes necessary.

```bash
cp -rv ./patina_bootchain/override/. ~/common/
```

3. Compile the Patina DXE core as a stand-alone module.

```bash
cd ./common/patina_core
cargo build
```bash

4. Compile the CIX code again.  The .FDF will reach into the patina core remnants folder to ingest the new DXE core.

## What Changes and Why

The copy command changes the following files in the CIX reference code.

### 1. The Rust DXE core (`patina_core`)

The Patina project is a collection of crates ingested by a platform specific DXE core driver.  So the patina_core folder is an example of an Orion O6 specific `main.rs` file configured to support the minimal compilation time configuation necessary for the core.

### 2. Swap the DXE core (`Sky1Common.fdf.inc`)

The C `DxeMain.inf` is replaced by a `FILE DXE_CORE` entry that embeds the Rust binary.  Its GUID must be `23C9322F-2AF2-476A-BC4C-26BC88266C71`, Patina's `DXE_CORE_ID`, because Patina finds the memory allocation HOB the DXE IPL created for it by that GUID.  Patina also provides the CPU architectural protocol and the GIC itself, so `CpuDxe` and `ArmGicDxe` are removed.  `TimerDxe` stays.

The file name in the FDF is relative to the package path.  Step 4 of the Quick Start copies the binary into `common/edk2-project/Patina/`, a directory the CIX script already adds to the package path when it exists, so nothing is copied into a submodule.

### 3. Replace the APRIORI list (`O6.fdf`, `Sky1Common.fdf.inc`)

The EDK II core dispatches the drivers in the `APRIORI DXE` list first and in order, no matter what their dependency expressions say.  Patina does not read the APRIORI file.  The workaround is to give each of those drivers a dependency expression of just `TRUE` and list them first in the firmware volume, in the original order.  Patina's first dispatch pass then loads them before anything else, in that order.

- Four rules (`COMPILE_TRUE_DEPEX` and `BINARY_TRUE_DEPEX` for `DXE_DRIVER` and `DXE_RUNTIME_DRIVER`) take the dependency expression from `Patina/True.depex` instead of the build.  The prebuilt CIX binary drivers need their own rule because their file comes from `|.efi`.
- `O6.fdf` lists the former APRIORI drivers with `INF RuleOverride = ...` where the APRIORI block was.  The `!if` conditions are unchanged.
- A driver can only be in a firmware volume once (`GenFv` fails with a duplicate file GUID), so those same drivers are removed from the shared `Sky1Common.fdf.inc` files that listed them a second time.
- `True.depex` is two bytes, the `TRUE` opcode `0x06` and `END` opcode `0x08`.  Step 4 of the Quick Start writes it.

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

The CIX binary-only `LcdGraphicsOutputDxe.efi` calls `LocateProtocol` with the constant `0x10` as the output pointer, which writes to address `0x10`.  Page 0 is mapped in the EDK II core so it goes unnoticed, Patina unmaps it and takes a data abort.  The [updated binary](./override/cix-edk2-non-osi/Silicon/CIX/Sky1/Drivers/LcdGraphicsOutputDxe/LcdGraphicsOutputDxe.efi) changes one instruction at file offset `0x3924` (`mov x2, #0x10` to `add x2, sp, #0xb8`, bytes `020280d2` to `e2e30291`) so the unused result goes to a stack slot.  Step 2 of the Quick Start copies this pre-patched binary into the CIX submodule.  It is byte for byte the binary `odp_bootchain` ships, and [its README](../odp_bootchain/modules/uefi/platform/OVERRIDE/Silicon/CIX/Sky1/Drivers/LcdGraphicsOutputDxe/README.md) has the full analysis.

### 7. Compiler compatibility (not Patina specific)

The CIX source predates GCC 15, which this repository's container and recent distributions use.  Three small fixes are needed to build with it, the same ones `odp_bootchain` carries:

| File | Fix |
| --- | --- |
| `O6.dsc` | `-std=gnu11`.  GCC 15 defaults to C23 where `()` means `(void)`, which breaks CIX function pointer tables. |
| `RadxaSetupVar.h` | Header guard `#define` matched to its `#ifndef` (`-Werror=header-guard`). |
| `MemConfigBinTool.c` | `main` returns `int`.  The old `void main` left an arbitrary exit status that failed `make`. |

## What Is Deliberately Left Out

Compared with `odp_bootchain` the following are not needed to boot Patina and are left out: the condensed DSC/FDF files, the secure services module, the quiet release logging profile, the Rust unit tests, and other ODP platform edits (the `MSFTThermal` ACPI table, the NOR flash size and TPL changes in `NorFlashStmmRuntimeDxe`, and the debug mode PCD removal in `PlatformLib`).

Patina requires that `ConnectController` is called for handles a driver creates during its entry point.  The ODP bootchain boots without driver changes for this, so none are made here.  If a driver is added that installs a protocol such as Block I/O in its entry point and it is not found by the boot manager, that requirement is where to look.

## Verification Status

The overrides were built from a clean tree on an aarch64 WSL (Ubuntu) host with GCC 15, and the firmware built and produced `cix_flash_all.bin`.  That build also carried three GCC 15 compatibility fixes (`-std=gnu11` in `O6.dsc`, a header guard in `RadxaSetupVar.h` and `int main` in `MemConfigBinTool.c`) that have since been removed on purpose, so **the current override set has not been built**.  Without them the unmodified CIX source is expected to fail with GCC 15, and is expected to build with the GCC version CIX advertises, which has not been tried.  The Rust core passes `cargo fmt --check` and `clippy -D warnings`.  In the earlier build the resulting firmware volume was compared with a build of the unmodified CIX code: the only differences were the Patina core added and `DxeMain`, `CpuDxe` and `ArmGicDxe` removed, and the former APRIORI drivers first, in order, each with a `TRUE` dependency expression.

The compressed volume used about 1.8 MiB of the 0x1F0000 byte UEFI image, leaving roughly 148 KiB.  Adding drivers or enabling Patina features will need room found elsewhere.

The image has not been booted on hardware.
