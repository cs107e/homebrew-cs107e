# CS107e Homebrew Tap

A Homebrew tap with formulas useful in CS107e. Install this tap using the
following command:

    $ brew tap cs107e/cs107e

## Install RISC-V Toolchain

To install the CS107e RISC-V embedded toolchain using Homebrew, run the following command:

    $ brew install riscv-gnu-toolchain-14

This installs gcc 14.2.0 (the same version as Ubuntu 26.04's
`gcc-riscv64-unknown-elf`), binutils 2.47, gdb 18.1 with a working
`target sim`, and `xfel` built from https://github.com/cs107e/xfel. The tools
use the `riscv64-unknown-elf-` prefix, matching the Ubuntu/WSL packages.
Bottles are provided for Apple Silicon and Intel Macs on macOS Sequoia (15)
and later.

`riscv-gnu-toolchain-13` is deprecated. If it is installed, remove it first,
since both install `riscv64-unknown-elf-*` tools:

    $ brew uninstall riscv-gnu-toolchain-13

## Install fixed riscv64-elf-gdb

Only needed with homebrew-core's `riscv64-elf-gcc`; `riscv-gnu-toolchain-14`
already includes a fixed gdb. homebrew-core's `riscv64-elf-gdb` 18.1 aborts in
`target sim` on any resume after a breakpoint (upstream bug
https://sourceware.org/bugzilla/show_bug.cgi?id=35187). This tap carries the
same formula with the fix:

    $ brew uninstall riscv64-elf-gdb     # if the core version is installed
    $ brew install cs107e/cs107e/riscv64-elf-gdb

## Old ARM toolchain

`arm-none-eabi-9` (gcc 9.2, Intel binaries) is the toolchain from the
Raspberry Pi era of CS107e, kept for reference:

    $ brew install cs107e/cs107e/arm-none-eabi-9

## WSL and Linux downloads

The WSL and Linux install guides download prebuilt files from the
[`wsl-tools` release](https://github.com/cs107e/homebrew-cs107e/releases/tag/wsl-tools):

- `riscv64-gdb-wsl.tar.xz`: riscv64-unknown-elf-gdb for x86-64 Ubuntu 26.04,
  built by `scripts/build-gdb.sh` (see `.github/workflows/wsl-gdb.yml`)
- `xfelWin32.tar.gz`: xfel for Windows, with Zadig and a Mango Pi preset

## Maintainers: binaries go in Releases

Don't commit binaries to this repo. Everything in git history stays in every
`brew tap` clone forever (the history was rewritten in Dec 2026 to remove
1.5 GB of old toolchains). Bottles and downloads are GitHub Release assets;
the workflow files describe how to publish each.
