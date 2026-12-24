class RiscvGnuToolchain13 < Formula
  desc "Pre-built RISC-V GNU toolchain for CS107e"
  homepage "https://cs107e.github.io/guides/install/"
  version "13.3-2025q1-cs107e"

  # Winter 2027 moved to riscv-gnu-toolchain-14 (gcc 14.2, matching Ubuntu 26.04)
  deprecate! date: "2026-12-24", because: "is replaced by riscv-gnu-toolchain-14",
             replacement_formula: "riscv-gnu-toolchain-14"

  depends_on "libusb"
  depends_on "pkg-config"
  depends_on "isl"
  depends_on "gettext"
  depends_on "zstd"
  depends_on "libmpc"

  conflicts_with "riscv-gnu-toolchain-14", because: "both install riscv64-unknown-elf-* tools"

  if Hardware::CPU.arm?
    url "https://github.com/cs107e/homebrew-cs107e/releases/download/riscv-gnu-toolchain-13/riscv-gnu-toolchain-arm.13.tar.gz"
    sha256 "d2a394e89898c116acb9f97ded6a27da762d2c3fb3cf884f760434fb4166ab0c"
  else
    url "https://github.com/cs107e/homebrew-cs107e/releases/download/riscv-gnu-toolchain-13/riscv-gnu-toolchain-intel.13.tar.gz"
    sha256 "a4b9a76916a3972225163ff434512bdbe33c830e6f7f51430a0ab61c0106f7ae"

  end

  def install
    # Homebrew extracts tarballs automatically, so just install the files
    ohai "Installing binaries, libraries and man pages..."
    prefix.install %w[main/bin main/lib main/libexec main/share main/riscv64-unknown-elf]
  end
end

