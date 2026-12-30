#!/bin/bash
#  Reverse storage order (Scalar_Storage_Order): build each program here at
#  several optimization levels, run it, and compare what it prints, which is
#  the bytes of objects and the values read back from them, with its .out
#  file. For order1_check and order2_check that's the output of the same
#  program built with GNAT (GCC); see README.md.
#
#  Environment:
#    GNAT_LLVM     directory with llvm-gnatmake (default:
#                  ../../llvm-interface/bin)
#
#  Exit status: 0 if every program passed

set -u
here=$(cd "$(dirname "$0")" && pwd)
bin=$(cd "${GNAT_LLVM:-$here/../../llvm-interface/bin}" && pwd) || exit 1
PATH=$bin:$PATH
out=$(mktemp -d) || exit 1
trap 'rm -rf "${out:?}"' EXIT
cd "$out" || exit 1

failed=0
for expected in "$here"/*.out; do
  main=$(basename "$expected" .out)
  for opt in -O0 -O1 -O2 -Os; do
    if llvm-gnatmake -q -f -gnatws $opt "$here/$main.adb" > log 2>&1 &&
       timeout 60 "./$main" > log 2>&1 && diff "$expected" log > diff.log
    then
      echo "PASS: $main $opt"
    else
      cat log
      [ ! -s diff.log ] || { echo "--- expected, +++ printed"; cat diff.log; }
      echo "FAIL: $main $opt"
      failed=1
    fi
    rm -f diff.log
  done
done
exit $failed
