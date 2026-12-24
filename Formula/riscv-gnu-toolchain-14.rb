class RiscvGnuToolchain14 < Formula
  desc "RISC-V bare-metal toolchain for CS107e (gcc, binutils, gdb, xfel)"
  homepage "https://cs107e.github.io/guides/install/"
  # gcc 14.2.0 matches Ubuntu 26.04's gcc-riscv64-unknown-elf
  url "https://ftpmirror.gnu.org/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz"
  mirror "https://ftp.gnu.org/gnu/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz"
  sha256 "a7b39bc69cbf9e25826c5a60ab26477001f7c08d85cec04bc0e29cabed6f3cc9"
  license all_of: [
    "GPL-3.0-or-later",
    { "GPL-3.0-or-later" => { with: "GCC-exception-3.1" } },
  ]

  bottle do
    root_url "https://github.com/cs107e/homebrew-cs107e/releases/download/riscv-gnu-toolchain-14-14.2.0"
    sha256 arm64_sequoia: "3b6d77950a04b9230bfa6e46c760ab6ffe2fb86fb80310ad9a81d9ea028c9c48"
    sha256 sequoia:       "b26b4c26172d6fefef0b50cf8e69f133dde11316534de3f88f66afd0b2e673dc"
  end

  depends_on "pkgconf" => :build
  depends_on "texinfo" => :build
  depends_on "gmp"
  depends_on "libmpc"
  depends_on "libusb" # xfel
  depends_on "mpfr"
  depends_on "readline"

  uses_from_macos "expat", since: :sequoia
  uses_from_macos "ncurses"
  uses_from_macos "zlib"

  # Tools are named riscv64-unknown-elf-*, the same as the Ubuntu/WSL packages,
  # so the old prebuilt toolchain must not be linked at the same time.
  conflicts_with "riscv-gnu-toolchain-13", because: "both install riscv64-unknown-elf-* tools"

  resource "binutils" do
    url "https://ftpmirror.gnu.org/binutils/binutils-2.47.tar.bz2"
    mirror "https://ftp.gnu.org/gnu/binutils/binutils-2.47.tar.bz2"
    sha256 "3068128c75cda9f898ccb4211d360246e8e195ffcc9dfb655b23ae23a54800e8"
  end

  resource "gdb" do
    url "https://ftpmirror.gnu.org/gdb/gdb-18.1.tar.xz"
    mirror "https://ftp.gnu.org/gnu/gdb/gdb-18.1.tar.xz"
    sha256 "cd9fc3fe2b47743840e42c1592d3d87f8302eb18639c0b8b4ba0898002e2348f"
  end

  # CS107e fork of xfel (Mango Pi FEL loader): upstream xboot/xfel plus
  # clearer error messages and a shorter USB timeout
  resource "xfel" do
    url "https://github.com/cs107e/xfel/archive/8eab0be1aac9bdf4c251e20bbcd3e094453b28a7.tar.gz"
    version "1.3.2-cs107e-8eab0be"
    sha256 "4e475ab8f5abb9f05360b5ad0ec2f1ce7cb8329e2ea72be1bcb0cbffa3f3b9e8"
  end

  deny_network_access!

  def target
    "riscv64-unknown-elf"
  end

  def install
    # binutils first: gcc picks up as/ld from #{prefix}/#{target}/bin
    resource("binutils").stage do
      system "./configure", "--target=#{target}",
                            "--prefix=#{prefix}",
                            "--libdir=#{lib}/#{target}",
                            "--infodir=#{info}/#{target}",
                            "--with-system-zlib",
                            "--without-zstd",
                            "--disable-nls",
                            "--disable-gdb",
                            "--disable-gdbserver",
                            "--disable-sim"
      system "make"
      system "make", "install"
    end

    # gcc: C only, no libc (CS107e supplies its own library).
    # libgcc variants: gcc's default riscv-elf set, plus rv64im/lp64 (the
    # CS107e flags), which Ubuntu's gcc-riscv64-unknown-elf also ships.
    multilibs = %w[
      rv32i-ilp32 rv32im-ilp32 rv32iac-ilp32 rv32imac-ilp32 rv32imafc-ilp32f
      rv64im-lp64 rv64imac-lp64 rv64imafdc-lp64d
    ].map { |m| "#{m}--" }.join(";")
    mkdir "gcc-build" do
      system "../configure", "--target=#{target}",
                             "--prefix=#{prefix}",
                             "--infodir=#{info}/#{target}",
                             "--with-as=#{bin}/#{target}-as",
                             "--with-ld=#{bin}/#{target}-ld",
                             "--disable-nls",
                             "--without-isl",
                             "--disable-lto",
                             "--with-multilib-generator=#{multilibs}",
                             "--without-headers",
                             "--with-system-zlib",
                             "--without-zstd",
                             "--enable-languages=c"
      system "make", "all-gcc"
      system "make", "install-gcc"
      system "make", "all-target-libgcc"
      system "make", "install-target-libgcc"
    end
    # FSF-related man pages may conflict with native gcc
    rm_r(share/"man/man7")

    resource("gdb").stage do
      # Work around `mvwaddstr` and `mvwaddnstr` in macOS ncurses writing nothing,
      # which leaves TUI windows such as `layout regs` empty (from homebrew-core,
      # https://github.com/Homebrew/homebrew-core/issues/224294)
      system "patch", "-p1", "-i", path.dirname.parent/"Patches/gdb/macos-system-ncurses.patch"

      # The sed script that generates sim/<arch>/modules.c is rejected by BSD sed
      # ("extra characters at the end of p command"), and the error is masked by
      # a pipeline, leaving an empty module list. The sim engine is then never
      # initialized and `target sim` aborts on the first resume after a
      # breakpoint (sim-events.c: assertion nr_ticks_to_process != 0).
      # https://sourceware.org/bugzilla/show_bug.cgi?id=35187
      %w[sim/common/local.mk sim/Makefile.in].each do |f|
        inreplace f, "/;p}'", "/;p;}'"
      end

      mkdir "build" do
        system "../configure", "--target=#{target}",
                               "--prefix=#{prefix}",
                               "--datarootdir=#{share}/#{target}",
                               "--includedir=#{include}/#{target}",
                               "--infodir=#{info}/#{target}",
                               "--mandir=#{man}",
                               "--disable-binutils",
                               "--disable-ld",
                               "--disable-gas",
                               "--disable-gprof",
                               "--disable-nls",
                               "--enable-tui",
                               "--with-curses",
                               "--with-expat",
                               "--without-lzma",
                               "--without-python",
                               "--with-system-readline",
                               "--with-system-zlib",
                               "--without-zstd"
        ENV.deparallelize do # Error: common/version.c-stamp.tmp: No such file or directory
          system "make"
        end

        # Fail the build if the simulator module list came out empty again
        modules = File.read("sim/riscv/modules.c")
        odie "sim/riscv/modules.c has no modules" unless modules.include?("sim_install_engine")

        # Don't install bfd or opcodes again, binutils already did.
        # install-sim adds the standalone simulator, #{target}-run
        system "make", "install-gdb"
        system "make", "install-sim"
      end
    end

    resource("xfel").stage do
      system "make", "CC=#{ENV.cc}"
      bin.install "xfel"
    end
  end

  test do
    # Resuming from a breakpoint in the simulator must not abort (bug 35187).
    # The sim does not execute compressed (RVC) instructions, so build like CS107e: rv64im
    (testpath/"loop.c").write <<~C
      void _start(void) {
        volatile int n = 0;
        while (1) n++;
      }
    C
    system bin/"#{target}-gcc", "-march=rv64im", "-mabi=lp64", "-g", "-O0",
           "-nostdlib", "-ffreestanding", "-o", "loop.elf", "loop.c"
    assert_match "file format elf64-littleriscv", shell_output("#{bin}/#{target}-objdump -a loop.elf")

    # rv64im/lp64 code must link against a matching soft-float libgcc
    (testpath/"soft.c").write "float f(float a, float b) { return a * b + 1.0f; }\n"
    system bin/"#{target}-gcc", "-march=rv64im", "-mabi=lp64", "-nostdlib", "-ffreestanding",
           "-Wl,--entry=f", "-o", "soft.elf", "soft.c", "-lgcc"
    assert_match "__mulsf3", shell_output("#{bin}/#{target}-nm soft.elf")

    # The standalone simulator runs a program and returns its exit code
    (testpath/"exit.s").write <<~ASM
      .globl _start
      _start:
        li a0, 7
        li a7, 93
        ecall
    ASM
    system bin/"#{target}-gcc", "-march=rv64im", "-mabi=lp64", "-nostdlib", "-o", "exit.elf", "exit.s"
    shell_output("#{bin}/#{target}-run exit.elf", 7)

    assert_match "xfel(v1.3.2)", shell_output("#{bin}/xfel")
    assert_match "found no connected", shell_output("#{bin}/xfel version 2>&1", 255)

    output = shell_output("#{bin}/#{target}-gdb -nx -batch -ex 'target sim' -ex load " \
                          "-ex 'break loop.c:3' -ex run -ex continue -ex continue -ex 'print n' loop.elf 2>&1")
    refute_match "assertion failed", output
    assert_match "$1 = 2", output
  end
end
