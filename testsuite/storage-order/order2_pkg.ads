--  More types that have the reverse storage order, for Order2_Check

with System; use System;

package Order2_Pkg is

   type U8  is mod 2**8;
   type U16 is mod 2**16;
   type U24 is mod 2**24 with Size => 24;
   type U32 is mod 2**32;
   type U64 is mod 2**64;
   type Unsigned_5 is mod 2**5 with Size => 5;
   type Unsigned_7 is mod 2**7 with Size => 7;
   type Unsigned_10 is mod 2**10 with Size => 10;
   type Unsigned_14 is mod 2**14 with Size => 14;
   type S4  is range -8 .. 7 with Size => 4;
   type S12 is range -2048 .. 2047 with Size => 12;
   type Color is (Red, Green, Blue) with Size => 8;
   for Color use (Red => 3, Green => 77, Blue => 200);
   type Small_Float is new Float range 0.0 .. 100.0;
   subtype Small_Int is Short_Integer range -1000 .. 1000;

   --  A register, as a device driver would declare it

   type Reg_BE is record
      Enable : Boolean;
      Mode   : S4;
      Count  : S12;
      Flags  : U8;
      Prio   : Unsigned_7;
   end record with Volatile_Full_Access, Size => 32;
   for Reg_BE'Bit_Order use High_Order_First;
   for Reg_BE'Scalar_Storage_Order use High_Order_First;
   for Reg_BE use record
      Enable at 0 range 0 .. 0;
      Mode   at 0 range 1 .. 4;
      Count  at 0 range 5 .. 16;
      Flags  at 0 range 17 .. 24;
      Prio   at 0 range 25 .. 31;
   end record;

   --  Fields that cross the bytes of a 64-bit word, and a 24-bit scalar

   type Wide_BE is record
      A : U24;
      B : Unsigned_10;
      C : S12;
      D : U64;
      E : Unsigned_14;
      F : U24;
   end record;
   for Wide_BE'Bit_Order use High_Order_First;
   for Wide_BE'Scalar_Storage_Order use High_Order_First;
   for Wide_BE use record
      A at 0 range 0 .. 23;
      B at 0 range 60 .. 69;
      C at 0 range 70 .. 81;
      D at 0 range 82 .. 145;
      E at 0 range 146 .. 159;
      F at 0 range 160 .. 183;
   end record;

   --  Scalars whose validity can be checked, and default values

   type Checked_BE is record
      F : Small_Float := 12.5;
      I : Small_Int   := -7;
      C : Color       := Green;
      W : U24         := 16#ABCDEF#;
   end record;
   for Checked_BE'Bit_Order use High_Order_First;
   for Checked_BE'Scalar_Storage_Order use High_Order_First;

   --  An address, which can't be a link-time constant once swapped

   Target : aliased Integer := 5;

   type Addr_BE is record
      A : Address;
      N : U16;
   end record;
   for Addr_BE'Bit_Order use High_Order_First;
   for Addr_BE'Scalar_Storage_Order use High_Order_First;

   G_Addr : Addr_BE := (A => Target'Address, N => 16#1234#);

   type Addr_Arr_BE is array (1 .. 2) of Address;
   for Addr_Arr_BE'Scalar_Storage_Order use High_Order_First;

   G_Addrs : Addr_Arr_BE := (Target'Address, Null_Address);

   --  Complex numbers

   type Complex is record
      Re, Im : Float;
   end record;
   pragma Complex_Representation (Complex);

   type Cplx_Arr_BE is array (1 .. 3) of Complex;
   for Cplx_Arr_BE'Scalar_Storage_Order use High_Order_First;

   type Cplx_Rec_BE is record
      N : U16;
      Z : Complex;
   end record;
   for Cplx_Rec_BE'Bit_Order use High_Order_First;
   for Cplx_Rec_BE'Scalar_Storage_Order use High_Order_First;

   function Norm1 (Z : Complex) return Float is (abs Z.Re + abs Z.Im)
     with No_Inline;
   procedure Conj (Z : in out Complex) with No_Inline;

   --  Nested orders

   type Arr_LE is array (1 .. 2) of U16;
   for Arr_LE'Scalar_Storage_Order use Low_Order_First;
   type Arr_BE is array (1 .. 2) of U16;
   for Arr_BE'Scalar_Storage_Order use High_Order_First;

   type In_LE is record
      X : U32;
      A : Arr_BE;
   end record;
   for In_LE'Bit_Order use Low_Order_First;
   for In_LE'Scalar_Storage_Order use Low_Order_First;

   type Out_BE is record
      X : U32;
      L : In_LE;
      A : Arr_LE;
      Y : U16;
   end record;
   for Out_BE'Bit_Order use High_Order_First;
   for Out_BE'Scalar_Storage_Order use High_Order_First;

   type Out_Arr_BE is array (Positive range <>) of Out_BE;
   for Out_Arr_BE'Scalar_Storage_Order use High_Order_First;

   --  Arrays of 24-bit components, and bit-packed arrays of records

   type A24_BE is array (1 .. 5) of U24 with Component_Size => 24;
   for A24_BE'Scalar_Storage_Order use High_Order_First;

   type Pair_BE is record
      Hi : Unsigned_5;
      Lo : Unsigned_7;
   end record with Size => 12;
   for Pair_BE'Bit_Order use High_Order_First;
   for Pair_BE'Scalar_Storage_Order use High_Order_First;
   for Pair_BE use record
      Hi at 0 range 0 .. 4;
      Lo at 0 range 5 .. 11;
   end record;

   type Pairs_BE is array (1 .. 5) of Pair_BE with Pack;
   for Pairs_BE'Scalar_Storage_Order use High_Order_First;

   type Pairs_Small_BE is array (1 .. 2) of Pair_BE with Pack;
   for Pairs_Small_BE'Scalar_Storage_Order use High_Order_First;

   type Pairs_Big_BE is array (1 .. 12) of Pair_BE with Pack;
   for Pairs_Big_BE'Scalar_Storage_Order use High_Order_First;

   --  Derived types and extensions

   type Base_BE is record
      A : U32;
      B : U16;
   end record;
   for Base_BE'Bit_Order use High_Order_First;
   for Base_BE'Scalar_Storage_Order use High_Order_First;

   type Derived_BE is new Base_BE;

   --  Unconstrained arrays

   type Words_BE is array (Positive range <>) of U32;
   for Words_BE'Scalar_Storage_Order use High_Order_First;

   type Shorts_BE is array (Positive range <>) of Short_Integer;
   for Shorts_BE'Scalar_Storage_Order use High_Order_First;

   function Rev (W : Words_BE) return Words_BE with No_Inline;
   function Make (N : U16) return Out_BE with No_Inline;
   procedure Set_Reg (R : in out Reg_BE; Count : S12) with No_Inline;

end Order2_Pkg;
