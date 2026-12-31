# Patches for LLVM 21.1.8 as a WASI program

`build-llvm-wasi.sh` applies these after those in `../llvm-patches`, to build
LLVM's libraries for wasm32-wasip1. The LLVM of the native toolchains doesn't
get them.

## 0001-wasi-from-yowasp-21.1.4.patch

LLVM, Clang and lld without processes, signals and memory mapping.

- **Origin:** commit `c37f6c36d202f1454181a98a68fda9fb44b45671` of
  <https://github.com/YoWASP/llvm-project>, the tag `llvmorg-21.1.4+wasm`, by
  Catherine, under LLVM's licence (Apache-2.0 WITH LLVM-exception). Unchanged.

## 0002-include-cstdlib.patch

`CrashRecoveryContext.cpp` calls `abort` without including `<cstdlib>`, which
the libc++ of wasi-sdk 34 no longer provides through other headers.
