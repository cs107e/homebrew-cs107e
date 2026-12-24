class Riscv64ElfGdb < Formula
  desc "GNU debugger for riscv64-elf cross development (CS107e: fixed target sim)"
  homepage "https://www.gnu.org/software/gdb/"
  url "https://ftpmirror.gnu.org/gdb/gdb-18.1.tar.xz"
  mirror "https://ftp.gnu.org/gnu/gdb/gdb-18.1.tar.xz"
  sha256 "cd9fc3fe2b47743840e42c1592d3d87f8302eb18639c0b8b4ba0898002e2348f"
  license "GPL-3.0-or-later"

  bottle do
    root_url "https://github.com/cs107e/homebrew-cs107e/releases/download/riscv64-elf-gdb-18.1"
    sha256 arm64_tahoe: "7aa8772e90ae86c0aae1b8bd73c41eb240104968132ae6f1ae24be0cfb320c2d"
  end

  # Based on homebrew-core's riscv64-elf-gdb, plus a fix for the simulator.
  # Upstream bug: https://sourceware.org/bugzilla/show_bug.cgi?id=35187

  depends_on "pkgconf" => :build
  depends_on "texinfo" => :build
  depends_on "riscv64-elf-gcc" => :test
  depends_on "gmp"
  depends_on "mpfr"
  depends_on "python@3.15"
  depends_on "readline"
  depends_on "xz" # required for lzma support
  depends_on "zstd"

  uses_from_macos "expat", since: :sequoia # minimum macOS due to python
  uses_from_macos "ncurses"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # Work around `mvwaddstr` and `mvwaddnstr` in macOS ncurses writing nothing,
  # which leaves TUI windows such as `layout regs` empty (from homebrew-core)
  patch do
    file "Patches/gdb/macos-system-ncurses.patch"
    type :unofficial
    resolves "https://github.com/Homebrew/homebrew-core/issues/224294"
  end

  deny_network_access!

  def install
    # The sed script that generates sim/<arch>/modules.c is rejected by BSD sed
    # ("extra characters at the end of p command"), and the error is masked by
    # a pipeline, leaving an empty module list. The sim engine is then never
    # initialized and `target sim` aborts on the first resume after a
    # breakpoint (sim-events.c: assertion nr_ticks_to_process != 0).
    # https://sourceware.org/bugzilla/show_bug.cgi?id=35187
    %w[sim/common/local.mk sim/Makefile.in].each do |f|
      inreplace f, "/;p}'", "/;p;}'"
    end

    target = "riscv64-elf"
    args = %W[
      --target=#{target}
      --datarootdir=#{share}/#{target}
      --includedir=#{include}/#{target}
      --infodir=#{info}/#{target}
      --mandir=#{man}
      --disable-binutils
      --disable-nls
      --enable-tui
      --with-curses
      --with-expat
      --with-lzma
      --with-python=#{python3}
      --with-system-readline
      --with-system-zlib
      --with-zstd
    ]

    mkdir "build" do
      system "../configure", *args, *std_configure_args
      ENV.deparallelize # Error: common/version.c-stamp.tmp: No such file or directory
      system "make"

      # Fail the build if the simulator module list came out empty again
      odie "sim/riscv/modules.c has no modules" unless File.read("sim/riscv/modules.c").include?("sim_install_engine")

      # Don't install bfd or opcodes, as they are provided by binutils
      system "make", "install-gdb"
    end
  end

  test do
    (testpath/"test.c").write "void _start(void) {}"
    system formula_opt_bin("riscv64-elf-gcc")/"riscv64-elf-gcc", "-g", "-nostdlib", "test.c"
    assert_match "Symbol \"_start\" is a function at address 0x",
          shell_output("#{bin}/riscv64-elf-gdb -batch -ex 'info address _start' a.out")

    # Resuming from a breakpoint in the simulator must not abort (bug 35187)
    (testpath/"loop.s").write <<~ASM
      .globl _start
      _start:
        li a0, 1
        addi a0, a0, 1
        j _start
    ASM
    # The sim does not execute compressed (RVC) instructions, so build like CS107e: rv64im
    system formula_opt_bin("riscv64-elf-gcc")/"riscv64-elf-gcc", "-march=rv64im", "-mabi=lp64",
           "-g", "-nostdlib", "-o", "loop.elf", "loop.s"
    output = shell_output("#{bin}/riscv64-elf-gdb -nx -batch -ex 'target sim' -ex load " \
                          "-ex 'break _start' -ex run -ex continue -ex 'print $a0' loop.elf 2>&1")
    refute_match "assertion failed", output
    assert_match "$1 = 2", output
  end
end
