Reverse storage order
=====================

Programs that use `Scalar_Storage_Order` (and `Bit_Order`) to store scalars in
the byte order that is not the one of the machine, as in a network packet or a
register of a big-endian device on a little-endian machine. Each prints the
bytes of its objects and the values it reads back from them, and `run.sh`
compares that with the `.out` file, at `-O0`, `-O1`, `-O2` and `-Os`.

    ./run.sh

GCC's own tests of this are `gnat.dg/sso` and `gnat.dg/sso*`, which
`../gnat-dg` runs. These programs add what those don't cover.

| Program        | Expected output                                           |
|----------------|-----------------------------------------------------------|
| `order1_check` | what the same program prints when built with GNAT (GCC 15.2), at `-O0` and `-O2` |
| `order2_check` | likewise                                                  |
| `order_values` | the values that the language requires; GNAT (GCC 15.2) prints others for these two cases |

To make an `.out` file again with GNAT:

    gnatmake -q -gnatws order1_check.adb && ./order1_check > order1_check.out

The programs avoid bits that no component covers, whose value is arbitrary.
The expected output is for a little-endian machine with 64-bit addresses: the
bytes of the objects with the big-endian order are the same on every machine,
but some of the programs' own checks are not.

Not supported, as with GCC: a component of the x86 extended floating-point
type (`Long_Long_Float`) in a type with the reverse storage order, which is
rejected.
