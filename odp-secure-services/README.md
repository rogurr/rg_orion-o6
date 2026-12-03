# Secure Services

This demonstration project contains the Orion O6 secure partition code, which runs in S-EL2 under Hafnium.

## Quick Start Guide

Build the embedded controller (EC) secure partition from this directory:

```sh
make all
```

The release profile is built by default. The binary and generated DTS file are placed in `build/`:

- `build/orion-o6-ec-sp.bin`
- `build/orion-o6-ec-sp.dts`

Cargo target artifacts are also stored in `build/`. The Rust `Cargo.lock` remains alongside the Cargo manifest. Run `make clean` to remove the local build outputs.

The DTS and linker addresses must match those defined by the TF-A and Hafnium images. The Orion O6 DTS manifest and linker scripts are in `platform/linker/`:

```
orion-o6-ec-sp.dts
orion-o6.ld
```

Keep the partition UUID, load address, image size, and entry-point offset in the DTS manifest consistent with the corresponding TF-A and Hafnium configuration.
