# CS107e Homebrew Tap

A Homebrew tap with formulas useful in CS107e. Install this tap using the
following command:

    $ brew tap cs107e/cs107e

## Install RISC-V Toolchain

To install the CS107e RISC-V embedded toolchain using Homebrew, run the following command:

    $ brew install riscv-gnu-toolchain-13

## Install fixed riscv64-elf-gdb

homebrew-core's `riscv64-elf-gdb` 18.1 aborts in `target sim` on any resume
after a breakpoint (upstream bug
https://sourceware.org/bugzilla/show_bug.cgi?id=35187). This tap carries the
same formula with the fix:

    $ brew uninstall riscv64-elf-gdb     # if the core version is installed
    $ brew install cs107e/cs107e/riscv64-elf-gdb

A bottle is provided for Apple Silicon on macOS 26; other systems build from
source (about 5–20 minutes).
    
