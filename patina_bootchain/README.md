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

### 2. File: edk2-non-osi/Silicon/CIX/Sky1/Drivers/LcdGraphicsOutputDxe/LcdGraphicsOutputDxe.efi

Due to Patina's more stringent checking of memory usage, this pre-compiled binary was found to have code that used an uninitialized NULL pointer.  Since the code is not available, AI was able to patch the binary directly.  The issue has been fed back to the owner of the original code.

### 3. File: edk2-platforms/Platform/CIX/Sky1/Library/PlatformLib/ArmPlatformLibMem.c

Patina has requirements for properly defining memory usage through the use of HOBs.  This file was re-written to follow the rules outlined by the [Patina documentation](https://opendevicepartnership.github.io/patina/integrate/patina_dxe_core_requirements.html) to remove region overlaps, define all regions, and to use the latest HOB versions defined in the spec.

### 4. File: edk2-platforms/Platform/CIX/Sky1/Sky1Common.fdf.inc

The first change in this file is to remove the EDKII DXE Main driver and insert a link to ingest the new Patina DXE driver.  Since the Patina is compiled independently, the .fdf only needs to point to the final binary to add it to the firmware volume.

The second change is marked by APRIORI_OVERRIDE.  Patina does not [support a priori file](https://opendevicepartnership.github.io/patina/integrate/patina_dxe_core_requirements.html#12-a-priori-driver-dispatch-is-not-allowed), so these changes are a workaround until the original reference code can be updated to properly support a dependency expression in all drivers.  The drivers are being commented out here so the priori section can be used to make sure they load in the proper sequence.

### 5. File: edk2-platforms/Platform/Radxa/Orion/O6/O6.fdf

This file contains the original priori list which is now being used to force those specific files to be at the top of the drivers listed in the firmware volume and forces each dependency expression to be TRUE.  Then when the dispatcher loads this first firmware volume, they all have a DEPEX that is satisfied so they load in sequence before any other drivers.  This is not a recommended mechanism to work around the requirement of having a valid dependency expression without a priori list, but is being used in this demonstration to show what needs to be done to boot.

The changes to the rule section are changes that force the build scripts to use a TRUE depex instead of evaluating what GUIDs are in the driver's .inf file.

### 6. File: edk2-platforms/Platform/Radxa/Platforms/CIX/Sky1/Sky1Common.fdf.inc

Same change as the Sky1Common.fdf.inc to remove a driver in the priori list.

### 7. File: edk2-platforms/Silicon/CIX/Sky1/Drivers/NorFlashStmmRuntimeDxe/NorFlashStmmRuntimeDxe.c

The driver was declaring the flash as MMIO with `AddMemorySpace`, but it was already being declared by the HOBs, so this code removed the duplicate declaration.
