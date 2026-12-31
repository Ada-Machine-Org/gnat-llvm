#!/bin/sh
#  Build GNAT-LLVM as WebAssembly (wasm32-wasip1), to compile Ada in a browser
#  or in any other WASI host. Ada Machine's IDE does.
#
#  Usage: build-wasi-compiler.sh OUT_DIR    (run from the checkout root)
#
#  Produces in OUT_DIR:
#    gnat1.wasm     the compiler (llvm-gnat1), and the linker: called as
#                   ld.lld, it is that. Both share one copy of LLVM
#    gnatbind.wasm  the binder
#    *.wasm.gz      the same, compressed
#
#  Run it after "build-toolchain.sh sources compiler wasm" and make-dist.sh:
#  it takes the generated sources of the native compiler, and compiles them
#  with the toolchain that was packaged.
#
#  Environment:
#    TOOLCHAIN     that toolchain, unpacked
#    LLVM_WASI     LLVM for WASI, from build-llvm-wasi.sh
#    WASI_SYSROOT  the wasi-sdk sysroot, with libc++
#    WASM_OPT      Binaryen's wasm-opt (emsdk has one)
#    WORK          build directory (default: llvm-interface/obj-wasi)
#    JOBS          parallel jobs (default: nproc)

set -eu

OUT=$1
: "${TOOLCHAIN:?}" "${LLVM_WASI:?}" "${WASI_SYSROOT:?}" "${WASM_OPT:?}"
LI=$PWD/llvm-interface
HERE=$PWD/packaging/ci
JOBS=${JOBS:-$(nproc 2>/dev/null || sysctl -n hw.ncpu)}
WORK=${WORK:-$LI/obj-wasi}
TARGET=wasm32-wasip1
RTS=$TOOLCHAIN/lib/gnat-llvm/wasm32/rts-wasm-wasi-eh
export PATH="$TOOLCHAIN/bin:$PATH" GNAT_LLVM_PREFIX="$TOOLCHAIN"

for f in "$LI/obj/sinfo-nodes.ads" "$RTS/adalib/libgnat.a"; do
   [ -f "$f" ] || { echo "error: no $f" >&2; exit 1; }
done
LLVM_MAJOR=$(sed -n 's/.*LLVM_VERSION_MAJOR \([0-9]*\).*/\1/p' \
               "$LLVM_WASI/include/llvm/Config/llvm-config.h")

mkdir -p "$OUT" "$WORK"
OUT=$(cd "$OUT" && pwd)
WORK=$(cd "$WORK" && pwd)
rm -rf "$WORK/src"
mkdir -p "$WORK/src" "$WORK/obj"

#  Sources that differ from those of the native compiler come first

#  The default target: a WASI host is none, so take one that this LLVM has
sed 's/\(Default_Target_Triple.*:= \)".*"/\1"thumbv6m-none-eabi"/' \
  "$LI/obj/options-target.ads" > "$WORK/src/options-target.ads"
grep -q thumbv6m-none-eabi "$WORK/src/options-target.ads"

#  The runtime for WASI only has UTF-8 and brackets as encodings of wide
#  characters
for f in csets scng widechar; do
   cp "$LI/gnat_src/$f.adb" "$WORK/src/"
done
patch -s -d "$WORK/src" -p3 < "$HERE/gnat-wasi-encodings.patch"

#  Library units that the compiler uses and the runtime doesn't have
for f in "$LI"/gnat_src/libgnat/*.ad[sb]; do
   b=${f##*/}
   case $b in *__*) continue ;; esac     # variants for other systems
   if [ ! -e "$RTS/adainclude/$b" ] && [ ! -e "$LI/obj/$b" ]; then
      ln -s "$f" "$WORK/src/$b"
   fi
done

#  Only the sources (-aI): obj has the .ali files of the native compiler
INCLUDES="-aI$WORK/src -aI$LI -aI$LI/obj -aI$LI/gnat_src -aI$LI/ccg
  -aI$LI/../llvm-bindings/adainclude"
ADAFLAGS="--target=$TARGET -O1 -gnatg -gnatws -gnatpn
  -gnatep=$LI/prep.control -gnateDLLVM_Version_Major=$LLVM_MAJOR
  -gnatec=$LI/gnat.adc"

#  compile MAIN: compile it, all it needs, and its binder file. The names of
#  the object files are then in MAIN.objects. With -a, gnatmake also compiles
#  the units of the library that are in src.
compile () {
   # shellcheck disable=SC2086
   llvm-gnatmake -a -m -c -q -j"$JOBS" --RTS="$RTS" $INCLUDES "$1.adb" \
     -cargs $ADAFLAGS
   # shellcheck disable=SC2086
   llvm-gnatbind --RTS="$RTS" $INCLUDES -O="$1.objects" -o "b__$1.adb" "$1.ali"
   # shellcheck disable=SC2046,SC2086
   llvm-gcc -c --target=$TARGET --RTS="$RTS" $(echo "$INCLUDES" | sed 's/-aI/-I/g') \
     -gnatA -gnatws "b__$1.adb"
}

cd "$WORK/obj"
compile gnat1drv
compile gnatbind

CFLAGS="--target=$TARGET --sysroot=$WASI_SYSROOT -mcpu=lime1"
LIBCXX=$WASI_SYSROOT/include/$TARGET/noeh/c++/v1
CXXFLAGS="$CFLAGS --driver-mode=g++ -nostdinc++ -isystem $LIBCXX -std=c++17
  -fno-exceptions -fno-rtti -Oz -w -D_WASI_EMULATED_MMAN
  -isystem $LLVM_WASI/include -I$LI -I$LI/obj"
VERSION=$(cat "$LI/gcc/gcc/BASE-VER")
for f in "$LI/gcc_missing.c" "$LI/targext.c" "$LI/gnat_src/link.c"; do
   # shellcheck disable=SC2086
   clang $CFLAGS -O2 -Dlinux -DGNAT_VERSION_STRING="\"$VERSION\"" -c "$f"
done
for f in "$LI/llvm_wrapper.cc" "$LI/llvm_wrapper2.cc" "$HERE/wasi-main.cc"; do
   # shellcheck disable=SC2086
   clang $CXXFLAGS -c "$f"
done

#  link MAIN NAME FILE...: link it as NAME.wasm. The library of the runtime
#  comes after the objects, and only then LLVM and the C and C++ libraries.
link () {
   main=$1 name=$2
   shift 2
   # shellcheck disable=SC2046,SC2086
   clang $CFLAGS --driver-mode=g++ -L"$WASI_SYSROOT/lib/$TARGET/noeh" \
     -o "$name.wasm" "b__$main.o" $(grep '\.o$' "$main.objects") \
     link.o targext.o gcc_missing.o "$RTS/adalib/libgnat.a" "$@" \
     -lwasi-emulated-signal -lwasi-emulated-getpid \
     -lwasi-emulated-process-clocks -lwasi-emulated-mman -ldl \
     -Wl,--stack-first,--gc-sections,--strip-debug \
     -Wl,-z,stack-size=8388608,--max-memory=4294967296
   "$WASM_OPT" -Oz "$name.wasm" -o "$OUT/$name.wasm"
   gzip -9 -n -c "$OUT/$name.wasm" > "$OUT/$name.wasm.gz"
}

link gnatbind gnatbind
link gnat1drv gnat1 -Wl,--wrap=__main_argc_argv wasi-main.o llvm_wrapper.o \
  llvm_wrapper2.o "$LLVM_WASI"/lib/liblldELF.a "$LLVM_WASI"/lib/liblldCommon.a \
  "$LLVM_WASI"/lib/libclangBasic.a "$LLVM_WASI"/lib/libLLVM*.a
ls -l "$OUT"/gnat1.wasm* "$OUT"/gnatbind.wasm*
