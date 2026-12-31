#!/bin/sh
#  Build the static libraries of LLVM, clangBasic and lld for WASI
#  (wasm32-wasip1), to link a GNAT-LLVM that runs as WebAssembly itself, see
#  build-wasi-compiler.sh.
#
#  Usage: build-llvm-wasi.sh PREFIX
#
#  PREFIX gets lib/*.a, the headers and LLVM's licence.
#
#  Environment:
#    TOOLCHAIN     a gnat_llvm toolchain from make-dist.sh, made with
#                  LLVM_PREFIX and WASI_BUILTINS: its clang and wasm-ld are used
#    WASI_SYSROOT  the wasi-sdk sysroot, with libc++
#    LLVM_VERSION  release to build (default 21.1.8)
#    TARGETS       LLVM backends (default: the chips of Ada Machine's IDE)
#    EXPERIMENTAL_TARGETS
#                  backends LLVM calls experimental (default: none)
#    CC, CXX       host compilers, for LLVM's table generators
#    WORK          build directory (default: llvm-wasi-work)
#    JOBS          parallel jobs (default: nproc)

set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX=$1
: "${TOOLCHAIN:?}" "${WASI_SYSROOT:?}"
LLVM_VERSION=${LLVM_VERSION:-21.1.8}
TARGETS=${TARGETS:-ARM;AVR;RISCV}
EXPERIMENTAL_TARGETS=${EXPERIMENTAL_TARGETS:-}
CC=${CC:-cc}
CXX=${CXX:-c++}
JOBS=${JOBS:-$(nproc 2>/dev/null || sysctl -n hw.ncpu)}
WORK=${WORK:-$PWD/llvm-wasi-work}

mkdir -p "$WORK"
cd "$WORK"

if [ ! -d llvm-project ]; then
   git clone --depth 1 --branch "llvmorg-$LLVM_VERSION" \
     https://github.com/llvm/llvm-project.git
   for p in "$HERE"/llvm-patches/*.patch "$HERE"/llvm-patches-wasi/*.patch; do
      git -C llvm-project apply --whitespace=nowarn "$p"
   done
fi

#  LLVM is built without C++ exceptions, so with the libc++ without them.
#  Our clang doesn't look for it there by itself.
LIBCXX=wasm32-wasip1/noeh
cat > wasi.cmake <<EOF
set(CMAKE_SYSTEM_NAME WASI)
set(CMAKE_SYSTEM_VERSION 1)
set(CMAKE_SYSTEM_PROCESSOR wasm32)
set(WASI 1)
foreach(l C CXX ASM)
  set(CMAKE_\${l}_COMPILER "$TOOLCHAIN/bin/clang")
  set(CMAKE_\${l}_COMPILER_TARGET wasm32-wasip1)
endforeach()
set(CMAKE_AR "$TOOLCHAIN/bin/llvm-ar")
set(CMAKE_RANLIB "$TOOLCHAIN/bin/llvm-ranlib")
set(CMAKE_SYSROOT "$WASI_SYSROOT")
set(CMAKE_FIND_ROOT_PATH "$WASI_SYSROOT")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
set(CMAKE_C_FLAGS_INIT "-mcpu=lime1 -D_WASI_EMULATED_MMAN")
set(CMAKE_CXX_FLAGS_INIT "--driver-mode=g++ -mcpu=lime1 -D_WASI_EMULATED_MMAN -nostdinc++ -isystem \"$WASI_SYSROOT/include/$LIBCXX/c++/v1\"")
set(CMAKE_EXE_LINKER_FLAGS_INIT "-L\"$WASI_SYSROOT/lib/$LIBCXX\" -lwasi-emulated-mman")
EOF

common="-DCMAKE_BUILD_TYPE=MinSizeRel
  -DLLVM_ENABLE_ASSERTIONS=OFF
  -DLLVM_INCLUDE_TESTS=OFF
  -DLLVM_INCLUDE_EXAMPLES=OFF
  -DLLVM_INCLUDE_BENCHMARKS=OFF
  -DLLVM_INCLUDE_DOCS=OFF
  -DLLVM_INCLUDE_RUNTIMES=OFF
  -DLLVM_ENABLE_ZLIB=OFF
  -DLLVM_ENABLE_ZSTD=OFF
  -DLLVM_ENABLE_LIBXML2=OFF
  -DLLVM_ENABLE_LIBEDIT=OFF
  -DLLVM_ENABLE_LIBPFM=OFF
  -DCLANG_INCLUDE_TESTS=OFF
  -DCLANG_ENABLE_STATIC_ANALYZER=OFF
  -DCLANG_PLUGIN_SUPPORT=OFF"

#  The table generators run on this machine
# shellcheck disable=SC2086
cmake -G Ninja -S llvm-project/llvm -B native $common \
  -DCMAKE_C_COMPILER="$CC" \
  -DCMAKE_CXX_COMPILER="$CXX" \
  -DLLVM_ENABLE_PROJECTS=clang \
  -DLLVM_TARGETS_TO_BUILD=ARM
ninja -C native -j "$JOBS" llvm-min-tblgen llvm-tblgen clang-tblgen

# shellcheck disable=SC2086
cmake -G Ninja -S llvm-project/llvm -B wasi $common \
  -DCMAKE_TOOLCHAIN_FILE="$PWD/wasi.cmake" \
  -DLLVM_NATIVE_TOOL_DIR="$PWD/native/bin" \
  -DLLVM_ENABLE_PROJECTS="clang;lld" \
  -DLLVM_TARGETS_TO_BUILD="$TARGETS" \
  -DLLVM_EXPERIMENTAL_TARGETS_TO_BUILD="$EXPERIMENTAL_TARGETS" \
  -DLLVM_DEFAULT_TARGET_TRIPLE=thumbv6m-none-eabi \
  -DLLVM_ENABLE_THREADS=OFF \
  -DLLVM_ENABLE_PIC=OFF \
  -DLLVM_ENABLE_PLUGINS=OFF \
  -DLLVM_BUILD_STATIC=ON \
  -DLLVM_BUILD_TOOLS=OFF \
  -DLLVM_INCLUDE_UTILS=OFF \
  -DLLVM_TOOL_LTO_BUILD=OFF \
  -DLLVM_TOOL_GOLD_BUILD=OFF \
  -DCLANG_BUILD_TOOLS=OFF \
  -DLLD_BUILD_TOOLS=OFF

libs="LTO Passes"
for t in $(echo "$TARGETS;$EXPERIMENTAL_TARGETS" | tr ';' ' '); do
   libs="$libs ${t}CodeGen ${t}AsmParser"
done
files=
for l in $libs; do
   files="$files lib/libLLVM$l.a"
done
# shellcheck disable=SC2086
ninja -C wasi -j "$JOBS" clang-tablegen-targets $files \
  lib/libclangBasic.a lib/liblldELF.a lib/liblldCommon.a

mkdir -p "$PREFIX/lib" "$PREFIX/include"
cp wasi/lib/*.a "$PREFIX/lib/"
cp llvm-project/llvm/LICENSE.TXT "$PREFIX/"
for d in llvm-project/llvm/include wasi/include llvm-project/clang/include \
         wasi/tools/clang/include llvm-project/lld/include; do
   (cd "$d" && find . \( -name '*.h' -o -name '*.def' -o -name '*.inc' \) \
      -print | tar -cf - -T -) | tar -C "$PREFIX/include" -xf -
done
