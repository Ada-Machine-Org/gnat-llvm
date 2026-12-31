# Patches for LLVM 21.1.8

`build-llvm.sh` applies every `*.patch` in this directory, in the order of the
names, to a fresh checkout of `llvmorg-21.1.8`.

## 0001-xtensa-from-espressif-21.1.3.patch

LLVM 21's own Xtensa back end is experimental and cannot compile Ada with
run-time checks. Espressif maintains a more complete one for the ESP8266,
ESP32, ESP32-S2 and ESP32-S3.

- **Origin:** the difference between `llvmorg-21.1.3` and the tag
  `esp-21.1.3_20260408` of <https://github.com/espressif/llvm-project>, under
  LLVM's licence (Apache-2.0 WITH LLVM-exception).
- **Taken:** the Xtensa back end, its intrinsics and target parser, Clang's
  Xtensa target and driver support, and LLD's Xtensa relocations.
- **Left out, so that no other target changes:** everything for RISC-V
  (ESP32-P4), Espressif's own bare-metal driver and its changes to Clang's
  `BareMetal` tool chain, libunwind, clangd and CSKY, and the changes to
  `AsmMatcherEmitter.cpp`, `ModuleSymbolTable.cpp`, `Function.cpp` and
  `MCSubtargetInfo.h`. The first of these took back a correction of LLVM.
- **What remains in shared files** is guarded by the architecture or by a
  switch. `short_call` for MIPS moved to a handler of its own, with the same
  behaviour.

Making it again for a later LLVM: take the same difference between the new
Espressif tag and the LLVM release it is based on, and leave out the same
files.

## 0002-xtensa-unwind-atomics.patch

Three corrections to 0001, and Espressif's versions of the tests that differ
from LLVM's:

- **Unwind tables:** the offsets of saved registers were those from before the
  frame was rounded up to 16 bytes, so an exception restored registers from the
  wrong places. The return address has a register of its own number in the
  tables.
- **Exception registers:** Clang's `__builtin_eh_return_data_regno` returns the
  registers the back end uses (`a2`, `a3`).
- **ESP8266:** it has no `S32C1I`. With `+forced-atomics`, atomic operations
  that need it become calls of `__sync_*` instead of a failure of the
  instruction selector. The runtime has to supply those.

## 0003-avr-from-main.patch

LLVM 21.1.8 generates wrong code for AVR in several cases. These corrections
come from LLVM's `main`, adapted where the surrounding code differs:

    1a5376e06 79ea4980b  comparisons of wide unsigned and signed integers
    4a84f1055 8cd967345 928b14b0b c035d84e4 cdcc5d428
                         Z as pointer and result of one load; register classes
    c24830435 5b48a3040 3c6e3be6d caf64f6e8 446eb2c13 3d43a1c02
                         arguments on the stack, devices with a 3-byte PC
    50978096c            STD with a displacement above 63
    57e4a9225 da074f263  addresses of functions, indirect calls on avrtiny
    d83fc3c14 9f2900799  devices; relocations for all relative branches

And ours, which `main` lacks (as of 2026-12-29):

- Addresses of functions in static data are word addresses also for functions
  in address space 0, where GNAT-LLVM puts them.
- A dynamically sized object starts above the stack pointer. AVR's points to
  the first free byte, so the next push or call overwrote the object.
- ATtiny3214, 416auto, 424, 426, 427, 824, 826 and 827, which GCC 16 and
  avr-libc know.

Not taken: b4c67340b and f0f90203d (atomic operations inline; AVR has other
code for them in 21) and 1e985b6dd (no change in the generated code).

## 0004-xtensa-stack-alignment.patch

Three corrections of the stack on Xtensa, all ours. Espressif's back end and
LLVM's `main` have the same faults (as of 2026-12-30):

- **Over-aligned objects:** with an alignment above 32, the prologue of the
  windowed ABI computed the correction from the frame register before that was
  set, so the object was not aligned. It also changed the stack pointer with
  `ADD`; only `MOVSP` moves the caller's registers that can be below it. Now the
  limit is 16, the alignment of the stack pointer itself. An object of dynamic
  size got no alignment above 32 at all.
- **What cannot be aligned is an error:** the call0 ABI has no code for
  alignments above 16, and neither has the windowed ABI in a function with
  arguments in memory. LLVM compiled both without a word.
- **Stack alignment:** 16 bytes, as the ABI says, not 4. A call with arguments
  in memory from a function with an object of dynamic size left the stack
  pointer at a multiple of 4. `__BIGGEST_ALIGNMENT__` is 16 as in GCC.

## 0005-xtensa-boolean-registers.patch

Ours as well. A boolean register that is restored from the stack is one bit of
`BR`, but the code to restore `b0` to `b9` also cleared `b10` to `b15`, and that
for `b12` to `b15` cleared all other bits. It only concerns the ESP32 and
ESP32-S3, where the results of floating-point comparisons are in these
registers.

Saving one far from the stack pointer needs two registers. If none was free,
both were put aside in the same place, and one of them came back with the value
of the other.

## 0006-xtensa-scavenging-slot.patch

Ours. An address far from the stack pointer needs a register, and if none is
free, a place to save one. The call0 ABI (ESP8266) only had that place in frames
of 2 KB and more, but a byte is out of reach from 256 bytes on. In between, LLVM
stopped with "Cannot scavenge register without an emergency spill slot". Now
there is one above 100 bytes, as in the windowed ABI.

The instructions of the prologue also get the flag that marks them as such.
Without it, a register could be saved before the stack pointer was set, in the
frame of the caller, and read back from another address.

### LLVM's own tests

All of LLVM 21.1.8's tests for Xtensa pass; 0002 and 0004 update their text
where the frame is laid out differently. 30 of those for AVR fail with the
patches, because they compare text that changed. They are not updated in the
patch:

- 22 in `MC/AVR` and 3 in `CodeGen/AVR` (`jmp`, `branch-relaxation-long-*`)
  expect a branch without relocation; 9f2900799 always emits one.
- `return`, `dynalloca`, `lpmx`, `calling-conv/c/tiny` expect other registers.
- `pseudo/ELPMWRdZ.mir` names a register class that the instruction no longer
  accepts.
