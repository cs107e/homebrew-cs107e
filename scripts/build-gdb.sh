#!/bin/bash
# Build the prebuilt riscv64-unknown-elf-gdb used by the CS107e WSL and Linux
# install guides, packaged as riscv64-gdb-wsl.tar.xz. Run on Ubuntu 26.04 (the
# students' version), or let .github/workflows/wsl-gdb.yml run it in a container.
set -eu

# Use sudo only when not already root (CI containers run as root, without sudo)
SUDO=$([ "$(id -u)" = 0 ] || echo sudo)
export DEBIAN_FRONTEND=noninteractive

base_url=https://ftpmirror.gnu.org/gdb/   # redirects to a nearby GNU mirror
list_url=https://ftp.gnu.org/gnu/gdb/     # main site, for a dependable listing
# Package is just the gdb binary, unpacked flat into /usr/local/bin (see the install guides).
# Without Python, gdb needs nothing from its data directory (share/gdb) at run time.
prefix=/usr/local
# Archive name by architecture; x86-64 keeps its original name, which the guides use
case $(uname -m) in
  x86_64)  pkg=riscv64-gdb-wsl.tar.xz ;;
  aarch64) pkg=riscv64-gdb-linux-arm64.tar.xz ;;
  *)       echo "Unsupported architecture: $(uname -m)"; exit 1 ;;
esac
gdb_bin=riscv64-unknown-elf-gdb
configure_opts=(
  --target=riscv64-unknown-elf
  --prefix="$prefix"
  --with-system-readline
  --disable-nls
  --enable-tui            # fail if ncurses is missing instead of silently dropping TUI
  --with-curses
  --with-expat            # XML target descriptions
  # Turn off optional features explicitly, so the result doesn't depend on
  # which -dev packages happen to be on the build machine (and students don't
  # need extra libraries). Same feature set as the Homebrew formula.
  --disable-source-highlight
  --without-python
  --without-guile
  --without-lzma
  --without-zstd
  --without-debuginfod
  --without-babeltrace
  --without-xxhash
)
build_deps=(build-essential libgmp-dev libmpfr-dev libreadline-dev libncurses-dev libexpat1-dev pkg-config
            libarchive-tools curl ca-certificates)

fail() { msg "ERROR: $*"; exit 1; }
msg() { echo "==> $*"; }

usage() {
  echo "Usage: $0 [-d] [-b] <dir>"
  echo "   or: $0 -l"
  echo
  echo "  Options:"
  echo "    -b  Build gdb package from sources in <dir>"
  echo "    -d  Download gdb sources and extract to <dir>"
  echo "    -l  List available gdb sources"
  echo
  echo "  With -d, <dir> must be one of the options listed by -l, with the form gdb-<ver>."
  echo "  With -b, <dir> can be any directory with sources. Combined with -d, <dir> is restricted as with -d."
  echo
  echo "  Example:"
  echo "    $0 -db gdb-18.1"
  exit 1
}

install_deps() {
  msg "Installing dependencies..."
  $SUDO apt-get update
  $SUDO apt-get install -y "${build_deps[@]}"
}

do_build() {
  [[ ! -d "$dir" ]] && fail "$dir doesn't exist"
  cd "$dir"
  mkdir -p build && cd build
  msg "Running configure..."
  ../configure "${configure_opts[@]}"
  msg "Running make..."
  make -j$(nproc)
  cd ..
  do_install
}

do_dl() {
  [[ -d "$dir" ]] && fail "$dir already exists"
  local file=$dir.tar.xz
  local url=$base_url$file
  msg "Downloading $url..."
  curl -fL -o "$file" "$url"
  msg "Extracting $file..."
  bsdtar -xvJf "$file"   # bsdtar: GNU tar fails under WSL1 (no openat2)
  msg "Sources extracted at $PWD/$dir"
}

do_install() {
  local stage=$PWD/stage
  msg "Installing into $stage..."
  rm -rf "$stage"
  make -C build/gdb DESTDIR="$stage" install
  local bindir=$stage$prefix/bin
  strip "$bindir/$gdb_bin"
  msg "Creating $pkg..."
  # --uid/--gid record the file as owned by root (in place of fakeroot)
  bsdtar --uid 0 --gid 0 --uname root --gname root -cvJf "$pkg" -C "$bindir" "$gdb_bin"
  msg "Package created at $PWD/$pkg"
  echo "    Install with:"
  echo "      sudo apt install libarchive-tools libexpat1"
  echo "      sudo bsdtar -xvf $pkg -C /usr/local/bin"
  exit 0
}

do_list() {
  curl -fsSL "$list_url" | grep -o 'href="gdb-[0-9.]*\.tar\.xz"' | sed 's/^href="//; s/\.tar\.xz"$//' | sort -uV
  exit 0
}

build=0
dl=0
list=0
while getopts "bdl" opt; do
  case $opt in
    b) build=1 ;;
    d) dl=1 ;;
    l) list=1 ;;
    ?) usage
  esac
done
shift $((OPTIND - 1))

(( !(build + dl + list) )) && usage
(( list )) && do_list
dir=${1-}
[[ ! "$dir" ]] && usage
install_deps
if (( dl )); then do_dl; fi
if (( build )); then do_build; fi

