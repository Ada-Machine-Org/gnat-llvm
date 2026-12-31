//  Entry point of gnat1.wasm, see build-wasi-compiler.sh. It is the Ada
//  compiler and lld's linker for ELF in one: the name of the program in its
//  first argument decides, so that both share one copy of LLVM.
//
//  The runtime has a main function for WASI in the object with its argument
//  handling (adawebpack's wasi_argv.c). wasm-ld --wrap puts this one before
//  it.

#include "lld/Common/Driver.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/Support/raw_ostream.h"

#include <cstdio>

LLD_HAS_DRIVER (elf)

extern "C" int __real___main_argc_argv (int argc, char **argv);

extern "C" int
__wrap___main_argc_argv (int argc, char **argv)
{
  if (argc > 0 && llvm::StringRef (argv[0]).ends_with ("ld.lld"))
    {
      llvm::SmallVector<const char *, 64> args (argv, argv + argc);
      bool ok = lld::elf::link (args, llvm::outs (), llvm::errs (),
				/* exitEarly */ false,
				/* disableOutput */ false);

      llvm::outs ().flush ();
      return ok ? 0 : 1;
    }

  return __real___main_argc_argv (argc, argv);
}

//  WASI has no directory for temporary files, so wasi-libc has no tmpfile. The
//  compiler reports that when it needs one, for the call graph in an object.
extern "C" FILE *
tmpfile (void)
{
  return nullptr;
}
