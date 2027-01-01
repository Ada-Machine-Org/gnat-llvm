#!/bin/bash
#  Code generation for embedded targets, without running anything:
#    - every access to a device register is one load or store of 32 bits
#    - the switches for the instruction set reach the back end
#    - Long_Float has the attributes of the type that it is
#    - only the allocation of what can be huge has a check of the size
#    - a tagged type inside a subprogram, for AVR
#    - constants in the program memory of an AVR are read from there, and uses
#      that can't do that are errors
#    - a task with a stack whose size is computed from a discriminant
#
#  Environment:
#    GNAT_LLVM     directory with llvm-gcc (default: ../../llvm-interface/bin)
#    BB_RUNTIMES   checkout of bb-runtimes, for the last three (default:
#                  ../../llvm-interface/bb-runtimes)
#
#  Exit status: 0 if every check passed

set -u
here=$(cd "$(dirname "$0")" && pwd)
bin=$(cd "${GNAT_LLVM:-$here/../../llvm-interface/bin}" && pwd) || exit 1
out=$(mktemp -d) || exit 1
trap 'rm -rf "${out:?}"' EXIT
cd "$out" || exit 1
failed=0

result () {  # result STATUS NAME
  if [ "$1" = 0 ]; then echo "PASS: $2"; else echo "FAIL: $2"; failed=1; fi
}

#  Reading a component needs one load, writing one a load and a store, and an
#  aggregate only a store. The registers are the only objects at a constant
#  address, and LLVM never splits a volatile access of this size.
check_registers () {
  awk '
    /^define/ { name = $0; sub (/^.*@registers__/, "", name)
                sub (/\(.*/, "", name); kind = name; sub (/_.*/, "", kind)
                l = s = 0; next }
    /inttoptr/ {
      if ($0 ~ /= load volatile i32, ptr (inttoptr|getelementptr)/) l++
      else if ($0 ~ /store volatile i32 .*, ptr (inttoptr|getelementptr)/) s++
      else { print name ": " $0; bad = 1 } }
    /^}/ { if (kind == "read" || kind == "write" || kind == "set") {
             n++
             if (l != (kind != "set") || s != (kind != "read")) {
               print name ": " l " loads, " s " stores"; bad = 1 } } }
    END { if (n != 13) { print n " subprograms"; bad = 1 }; exit bad }' "$1"
}

for target in "thumbv6m-none-eabi -mcpu=cortex-m0plus" \
              "thumbv7em-none-eabihf -mcpu=cortex-m4" \
              "riscv32-none-elf -march=rv32imc -mabi=ilp32" \
              "riscv64-none-elf -march=rv64gc -mabi=lp64d -mcmodel=medany" \
              "xtensa-esp-unknown-elf -mcpu=esp8266 -mno-windowed" \
              "xtensa-esp-unknown-elf -mcpu=esp32 -mno-windowed"; do
  read -ra switches <<< "--target=$target"
  for opt in -O0 -O2; do
    "$bin/llvm-gcc" "${switches[@]}" $opt -gnat2022 -S -emit-llvm \
       "$here/registers.adb" -o registers.ll && check_registers registers.ll
    result $? "registers $target $opt"
  done
done

#  compiles SWITCHES -- INSTRUCTION...: the assembly of arith.adb contains
#  each of the instructions
compiles () {
  local switches=() ok=0 i
  while [ "$1" != -- ]; do switches+=("$1"); shift; done
  shift
  "$bin/llvm-gcc" "${switches[@]}" -O2 -S "$here/arith.adb" -o arith.s || ok=1
  for i in "$@"; do
    grep -qw -e "$i" arith.s || { echo "missing: $i"; ok=1; }
  done
  result $ok "arith ${switches[*]}"
}

compiles --target=riscv32-none-elf -march=rv32imc -mabi=ilp32 \
         -- mul divu __mulsf3
compiles --target=riscv32-none-elf -march=rv32i -mabi=ilp32 \
         -- __mulsi3 __udivsi3 __mulsf3
compiles --target=riscv32-none-elf -march=rv32imafc -mabi=ilp32f \
         -- mul divu 'fmul[.]s'
compiles --target=riscv64-none-elf -march=rv64gc -mabi=lp64d \
         -- mulw divuw 'fmul[.]s'
compiles --target=xtensa-esp-unknown-elf -mcpu=esp8266 -mno-windowed \
         -- mull __udivsi3 __mulsf3 'ret'
compiles --target=xtensa-esp-unknown-elf -mcpu=esp32 -mno-windowed \
         -- mull quou 'mul[.]s' 'ret'
compiles --target=xtensa-esp-unknown-elf -mcpu=esp32s3 \
         -- entry mull quou 'mul[.]s' 'retw'
compiles --target=thumbv6m-none-eabi -mcpu=cortex-m0plus \
         -- muls __aeabi_uidiv __aeabi_fmul
compiles --target=avr-unknown-unknown -mcpu=atmega328p \
         -- __mulsi3 __udivmodsi4 __mulsf3

"$bin/llvm-gcc" --target=avr-unknown-unknown -mcpu=atmega328p -S \
   "$here/avr_float.ads" -o avr_float.s
result $? "Long_Float on AVR"

for target in "avr-unknown-unknown -mcpu=atmega2560" \
              "thumbv7em-none-eabihf -mcpu=cortex-m4"; do
  read -ra switches <<< "--target=$target"
  "$bin/llvm-gcc" "${switches[@]}" -O1 -S "$here/alloc_check.ads" \
     -o alloc_check.s &&
  awk '/^new_/ { name = $1 } /^\.Lfunc_end/ { name = "" }
       name && /__gnat_malloc/ { calls++ }
       name && /__gnat_rcheck_SE_Object_Too_Large/ { checks = checks name }
       END { exit !(calls == 2 && checks == "new_row:") }' alloc_check.s
  result $? "size check $target"
done

#  The last three need a runtime library, of which the specs are enough
bb=$(cd "${BB_RUNTIMES:-$here/../../llvm-interface/bb-runtimes}" && pwd) ||
  exit 1
rts=$bb/gnat_rts_sources/include/rts-sources

mkdir avr
cp "$bb/src/system/system-xi-avr.ads" avr/system.ads
avr=(--target=avr -mcpu=atmega328p -nostdinc -Iavr -I"$here" -I"$rts/light"
     -I"$rts/gnat/parameters/light-small" -I"$rts/common")
"$bin/llvm-gcc" "${avr[@]}" -c "$here/local_tagged.adb"
result $? "local tagged type on AVR"

#  Every function reads with lpm, or calls nothing that would read the data
#  memory instead. In the table of addresses, pm() would be those of words.
for opt in -O0 -O2 -Os; do
  "$bin/llvm-gcc" "${avr[@]}" $opt -gnatp -S "$here/program_memory.adb" \
     -o program_memory.s &&
  awk '/^program_memory__[a-z_]*:/ { name = $1 }
       /^\.Lfunc_end/ { name = "" }
       name && $1 == "lpm" && !(name in read) { read[name]; n++ }
       $1 ~ /call$/ || /pm\(/ || /\.rodata|\.data\.rel/ { print; bad = 1 }
       END { if (n != 8) { print n + 0 " functions use lpm"; bad = 1 }
             exit bad }' program_memory.s
  result $? "constants in program memory $opt"
done

for use in PARAMETER STRING; do
  sed -E "/--  (PARAMETER|STRING)\$/{ /--  $use\$/!d; }" \
    "$here/program_memory_uses.adb" > program_memory_uses.adb
  ! "$bin/llvm-gcc" "${avr[@]}" -c program_memory_uses.adb > uses.log 2>&1 &&
    grep -q 'error: constant in program memory can only be read' uses.log
  result $? "error for a constant in program memory as $use"
done

#  S1, S2, B and Q are allocated in this order, with stacks of 4096, 8192,
#  2048 (and 4096 for the secondary stack) and 16384 bytes.
mkdir arm
cp "$bb/src/system/system-xi-armv6m-sfp.ads" arm/system.ads
cp "$bb/src/s-bbpara__nrf52.ads" arm/s-bbpara.ads
cp "$bb/src/s-bbcppr__old.ads" arm/s-bbcppr.ads
cp "$bb/src/s-bbcpsp__cortexm.ads" arm/s-bbcpsp.ads
for opt in -O0 -O2 "-O0 -g -gnatp"; do
  read -ra switches <<< "$opt"
  "$bin/llvm-gcc" --target=thumbv6m-none-eabi -mcpu=cortex-m0plus \
     "${switches[@]}" -S -emit-llvm -nostdinc -Iarm \
     -I"$rts/light-tasking" -I"$rts/light" -I"$rts/gnarl/sfp" \
     -I"$rts/gnarl/common" -I"$rts/gnarl/timer64" \
     -I"$rts/gnat/parameters/small" -I"$rts/secondary_stack/symbol" \
     -I"$rts/common" -I"$bb/arm/nordic/nrf52" \
     -I"$bb/arm/nordic/nrf52/nrf52832" -I"$bb/src" \
     "$here/task_size.adb" -o task_size.ll &&
  awk '/call .*@__gnat_malloc\(i32 [0-9]+\)/ {
         sub (/.*@__gnat_malloc\(i32 /, ""); size[++n] = $0 + 0 }
       END { if (n != 4 || size[1] < 4096 || size[2] - size[1] != 4096 ||
                 size[3] < 6144 || size[4] - size[1] != 12288) {
               print n " objects:", size[1], size[2], size[3], size[4]
               exit 1 } }' \
     task_size.ll
  result $? "task with a computed stack size $opt"
done
exit $failed
