--  Types that have the reverse storage order (Scalar_Storage_Order), and
--  objects of them at library level, for Order1_Check and Order_Values

with System;

package Order1_Pkg is

   type U16 is mod 2**16;
   type U32 is mod 2**32;
   type U64 is mod 2**64;

   type Color is (Red, Green, Blue);
   for Color use (Red => 16#0102#, Green => 16#0304#, Blue => 16#0506#);
   for Color'Size use 16;

   type Fix is delta 0.125 range -1000.0 .. 1000.0;
   for Fix'Size use 32;

   --  Plain record, no component clauses

   type Plain_BE is record
      A : U16;
      B : U32;
      C : U64;
      F : Float;
      D : Long_Float;
      E : Color;
      X : Fix;
      P : access Integer;
      Ch : Character;
   end record;
   for Plain_BE'Bit_Order use System.High_Order_First;
   for Plain_BE'Scalar_Storage_Order use System.High_Order_First;

   --  Bitfields

   type B3 is mod 2**3;
   type B5 is mod 2**5;
   type B12 is mod 2**12;

   type Bits_BE is record
      A : B3;
      B : B5;
      C : B12;
      D : Boolean;
      E : U32;
      F : B3;
   end record;
   for Bits_BE'Bit_Order use System.High_Order_First;
   for Bits_BE'Scalar_Storage_Order use System.High_Order_First;
   for Bits_BE use record
      A at 0 range 0 .. 2;
      B at 0 range 3 .. 7;
      C at 1 range 0 .. 11;
      D at 2 range 4 .. 4;
      E at 2 range 5 .. 36;
      F at 6 range 5 .. 7;
   end record;
   for Bits_BE'Size use 56;

   --  Nested bitfield record with the same order

   type Inner_BE is record
      X : B5;
      Y : B12;
      Z : B3;
   end record;
   for Inner_BE'Bit_Order use System.High_Order_First;
   for Inner_BE'Scalar_Storage_Order use System.High_Order_First;
   for Inner_BE use record
      X at 0 range 0 .. 4;
      Y at 0 range 5 .. 16;
      Z at 0 range 17 .. 19;
   end record;
   for Inner_BE'Size use 20;

   type Outer_BE is record
      A : B3;
      I : Inner_BE;
      B : B5;
      N : U16;
      T : B3;
      U : Boolean;
   end record;
   for Outer_BE'Bit_Order use System.High_Order_First;
   for Outer_BE'Scalar_Storage_Order use System.High_Order_First;
   for Outer_BE use record
      A at 0 range 0 .. 2;
      I at 0 range 3 .. 22;
      B at 0 range 23 .. 27;
      N at 0 range 28 .. 43;
      T at 0 range 44 .. 46;
      U at 0 range 47 .. 47;
   end record;
   for Outer_BE'Size use 48;

   --  Mixed orders, byte aligned

   type In_LE is record
      V : U32;
      W : U16;
   end record;
   for In_LE'Bit_Order use System.Low_Order_First;
   for In_LE'Scalar_Storage_Order use System.Low_Order_First;

   type Mixed_BE is record
      H : U32;
      L : In_LE;
      T : U16;
   end record;
   for Mixed_BE'Bit_Order use System.High_Order_First;
   for Mixed_BE'Scalar_Storage_Order use System.High_Order_First;

   type In_BE is record
      V : U32;
      W : U16;
   end record;
   for In_BE'Bit_Order use System.High_Order_First;
   for In_BE'Scalar_Storage_Order use System.High_Order_First;

   type Mixed_LE is record
      H : U32;
      L : In_BE;
      T : U16;
   end record;

   --  Padded scalar

   type Padded_BE is record
      I : Integer;
      J : U16;
   end record;
   for Padded_BE'Bit_Order use System.High_Order_First;
   for Padded_BE'Scalar_Storage_Order use System.High_Order_First;
   for Padded_BE use record
      I at 0 range 0 .. 63;
      J at 8 range 0 .. 31;
   end record;

   --  Arrays

   type Arr_BE is array (1 .. 4) of U32;
   for Arr_BE'Scalar_Storage_Order use System.High_Order_First;

   type Arr2_BE is array (1 .. 2, 1 .. 3) of U16;
   for Arr2_BE'Scalar_Storage_Order use System.High_Order_First;

   type Dyn_BE is array (Positive range <>) of U32;
   for Dyn_BE'Scalar_Storage_Order use System.High_Order_First;

   type Rec_Arr is array (1 .. 3) of In_BE;

   type WStr_BE is array (Positive range <>) of Wide_Character;
   for WStr_BE'Scalar_Storage_Order use System.High_Order_First;

   type Flt_Arr_BE is array (1 .. 2) of Long_Float;
   for Flt_Arr_BE'Scalar_Storage_Order use System.High_Order_First;

   --  Bit-packed arrays

   type Nine is mod 2**9;
   type PA27 is array (1 .. 3) of Nine;
   pragma Pack (PA27);
   for PA27'Size use 27;
   for PA27'Scalar_Storage_Order use System.High_Order_First;

   type PA32 is array (1 .. 8) of B3;
   for PA32'Component_Size use 4;
   for PA32'Size use 32;
   for PA32'Scalar_Storage_Order use System.High_Order_First;

   type PA_Bool is array (1 .. 13) of Boolean;
   pragma Pack (PA_Bool);
   for PA_Bool'Scalar_Storage_Order use System.High_Order_First;

   type PA_Big is array (1 .. 20) of B12;
   pragma Pack (PA_Big);
   for PA_Big'Scalar_Storage_Order use System.High_Order_First;

   type PA_Big_Bool is array (1 .. 100) of Boolean;
   pragma Pack (PA_Big_Bool);
   for PA_Big_Bool'Scalar_Storage_Order use System.High_Order_First;

   type With_PA_LE is record
      K : U16;
      A : PA32;
      M : U16;
   end record;

   type With_PA_BE is record
      K : U16;
      A : PA32;
      M : U16;
   end record;
   for With_PA_BE'Bit_Order use System.High_Order_First;
   for With_PA_BE'Scalar_Storage_Order use System.High_Order_First;

   --  Discriminants and variants

   subtype Small_Int is Integer range 0 .. 10;

   type Disc_BE (N : Small_Int := 2; Kind : Boolean := True) is record
      Pre : U32;
      Data : Dyn_BE (1 .. N);
      Post : U16;
      case Kind is
         when True  => I : Integer;
         when False => F : Float; G : U16;
      end case;
   end record;
   for Disc_BE'Bit_Order use System.High_Order_First;
   for Disc_BE'Scalar_Storage_Order use System.High_Order_First;

   --  Tagged

   type Tag_BE is tagged record
      A : U32;
   end record;
   for Tag_BE'Bit_Order use System.High_Order_First;
   for Tag_BE'Scalar_Storage_Order use System.High_Order_First;
   function Get (T : Tag_BE) return U32 is (T.A);

   type Tag2_BE is new Tag_BE with record
      B : U16;
   end record;
   for Tag2_BE'Scalar_Storage_Order use System.High_Order_First;
   overriding function Get (T : Tag2_BE) return U32 is (T.A + U32 (T.B));

   --  Library-level objects

   G_Plain : Plain_BE :=
     (A => 16#1234#, B => 16#89ABCDEF#, C => 16#0123456789ABCDEF#,
      F => 1.5, D => -2.25, E => Blue, X => 3.5, P => null, Ch => 'z');
   G_Bits : constant Bits_BE :=
     (A => 5, B => 19, C => 16#ABC#, D => True, E => 16#DEADBEEF#, F => 6);
   G_Arr  : Arr_BE := (16#11223344#, 16#55667788#, 16#99AABBCC#, 16#DDEEFF00#);
   G_PA27 : PA27 := (16#AB#, 16#CD#, 16#EF#);
   C_PA27 : constant PA27 := (16#12#, 16#134#, 16#56#);
   G_PA32 : PA32 := (1, 2, 3, 4, 5, 6, 7, 0);
   G_Ren  : U32 renames G_Arr (3);
   G_Ren2 : U16 renames G_Plain.A;
   G_WStr : constant WStr_BE := "AbC";
   G_Target : aliased Integer := 7;

   function Lib_Ident (X : Integer) return Integer is (X) with No_Inline;
   G_Ren3 : U32 renames G_Arr (Lib_Ident (4));
   G_Ren4 : Long_Float renames G_Plain.D;

   type U128 is mod 2**128;

   type Big_BE is record
      Q   : U128;
      S   : Short_Integer;
   end record;
   for Big_BE'Bit_Order use System.High_Order_First;
   for Big_BE'Scalar_Storage_Order use System.High_Order_First;

   function Small return In_BE;
   function Make_Arr (X : U32) return Arr_BE;
   procedure Bump (X : in out U32);
   procedure C_Bump (X : in out U32) with Convention => C;
   procedure C_Set (X : out U16; V : U16) with Convention => C;
   function Sum (A : Dyn_BE) return U32;

end Order1_Pkg;
