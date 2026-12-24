# CS107e Homebrew Tap

A Homebrew tap with formulas useful in CS107e. Install this tap using the
following command:

    $ brew tap cs107e/cs107e

## Install RISC-V Toolchain

To install the CS107e RISC-V embedded toolchain using Homebrew, run the following command:

    $ brew install riscv-gnu-toolchain-14

This installs gcc 14.2.0 (the same version as Ubuntu 26.04's
`gcc-riscv64-unknown-elf`), binutils 2.47, gdb 18.1 with a working
`target sim`, the standalone simulator `riscv64-unknown-elf-run`, and
`xfel` built from https://github.com/cs107e/xfel. The tools use the
`riscv64-unknown-elf-` prefix, matching the Ubuntu/WSL packages. A bottle is
provided for Apple Silicon on macOS 26 and later; other systems build from
source (about 10 minutes on Apple Silicon).

If the older prebuilt toolchain is installed, remove it first, since both
install `riscv64-unknown-elf-*` tools:

    $ brew uninstall riscv-gnu-toolchain-13

## Install fixed riscv64-elf-gdb

Only needed with homebrew-core's `riscv64-elf-gcc`; `riscv-gnu-toolchain-14`
already includes a fixed gdb. homebrew-core's `riscv64-elf-gdb` 18.1 aborts in `target sim` on any resume
after a breakpoint (upstream bug
https://sourceware.org/bugzilla/show_bug.cgi?id=35187). This tap carries the
same formula with the fix:

    $ brew uninstall riscv64-elf-gdb     # if the core version is installed
    $ brew install cs107e/cs107e/riscv64-elf-gdb

A bottle is provided for Apple Silicon on macOS 26; other systems build from
source (about 5–20 minutes).
