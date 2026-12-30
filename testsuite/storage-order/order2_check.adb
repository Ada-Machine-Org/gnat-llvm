--  More of what Order1_Check does: a device register with volatile full
--  access, fields that cross word boundaries, 24-bit scalars, validity
--  checks, addresses (which can't be link-time constants once swapped),
--  complex numbers, nested orders, bit-packed arrays of records, derived
--  types, slices and concatenations. order2_check.out is what GNAT (GCC
--  15.2) prints.

with Ada.Text_IO;              use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with System;                   use System;
with System.Storage_Elements;  use System.Storage_Elements;
with Order2_Pkg;                 use Order2_Pkg;

procedure Order2_Check is

   Hex : constant String := "0123456789abcdef";

   --  Gap has the bits of the first byte that no component covers, whose
   --  value is arbitrary: they are printed as 0.

   procedure Dump
     (Name : String; A : Address; Bits : Natural; Gap : Storage_Element := 0)
   is
      Len : constant Storage_Offset := Storage_Offset ((Bits + 7) / 8);
      Mem : Storage_Array (1 .. Len);
      for Mem'Address use A;
      pragma Import (Ada, Mem);
   begin
      Put (Name & " :");
      for J in Mem'Range loop
         declare
            B : constant Storage_Element :=
              (if J = 1 then Mem (J) and not Gap else Mem (J));
         begin
            Put (' ' & Hex (Natural (B) / 16 + 1)
                 & Hex (Natural (B) mod 16 + 1));
         end;
      end loop;
      New_Line;
   end Dump;

   procedure Val (Name : String; V : Long_Long_Integer) is
   begin
      Put_Line (Name & " =" & V'Image);
   end Val;

   procedure Bool (Name : String; B : Boolean) is
   begin
      Put_Line (Name & " = " & B'Image);
   end Bool;

   function Ident (X : Integer) return Integer is
   begin
      return X;
   end Ident;
   pragma No_Inline (Ident);

   type Bytes4 is array (1 .. 4) of Storage_Element;
   type Bytes8 is array (1 .. 8) of Storage_Element;

   function To_B4 is new Ada.Unchecked_Conversion (U32, Bytes4);
   function To_B4 is new Ada.Unchecked_Conversion (Float, Bytes4);
   function To_B4 is new Ada.Unchecked_Conversion (Small_Float, Bytes4);
   function To_U32 is new Ada.Unchecked_Conversion (Float, U32);
   function To_B8 is new Ada.Unchecked_Conversion (Address, Bytes8);
   function To_Reg is new Ada.Unchecked_Conversion (U32, Reg_BE);
   function To_U32 is new Ada.Unchecked_Conversion (Reg_BE, U32);

begin
   --  A register

   declare
      Raw : aliased U32 := 0;
      R   : Reg_BE with Address => Raw'Address, Import;
   begin
      R := (Enable => True, Mode => -3, Count => S12 (Ident (-1000)),
            Flags => 16#A5#, Prio => 100);
      Dump ("R", Raw'Address, 32);
      Val ("R.Mode", Long_Long_Integer (R.Mode));
      Val ("R.Count", Long_Long_Integer (R.Count));
      Val ("R.Flags", Long_Long_Integer (R.Flags));
      Val ("R.Prio", Long_Long_Integer (R.Prio));
      Bool ("R.Enable", R.Enable);
      R.Mode := S4 (Ident (7));
      R.Count := R.Count + 1;
      R.Prio := R.Prio / 3;
      Dump ("R", Raw'Address, 32);
      Set_Reg (R, 2047);
      Dump ("R", Raw'Address, 32);
      Val ("R.Count", Long_Long_Integer (R.Count));
      Bool ("R.Enable", R.Enable);
      Raw := To_U32 (R);
      R := To_Reg (Raw);
      Dump ("R", Raw'Address, 32);
      R.Flags := R.Flags xor 16#FF#;
      Dump ("R", Raw'Address, 32);

      declare
         Copy : Reg_BE := R;
      begin
         Copy.Mode := -8;
         R := Copy;
         Val ("R.Mode", Long_Long_Integer (R.Mode));
         Dump ("R", Raw'Address, 32);
      end;
   end;

   --  Wide fields

   declare
      W : Wide_BE := (A => 16#123456#, B => 16#2AB#, C => -1234,
                      D => 16#0102030405060708#, E => 16#155#,
                      F => U24 (Ident (16#FEDCBA#)));
   begin
      Dump ("W.A", W'Address, 24);
      Dump ("W tail", W'Address + 7, 128, Gap => 16#F0#);
      Val ("W.A", Long_Long_Integer (W.A));
      Val ("W.B", Long_Long_Integer (W.B));
      Val ("W.C", Long_Long_Integer (W.C));
      Val ("W.D hi", Long_Long_Integer (W.D / 2**32));
      Val ("W.D lo", Long_Long_Integer (W.D mod 2**32));
      Val ("W.E", Long_Long_Integer (W.E));
      Val ("W.F", Long_Long_Integer (W.F));
      W.A := W.A + 1;
      W.B := W.B + 1;
      W.C := W.C - 1;
      W.D := W.D * 3;
      W.E := not W.E;
      W.F := W.F - 16#10000#;
      Dump ("W.A", W'Address, 24);
      Dump ("W tail", W'Address + 7, 128, Gap => 16#F0#);
      Val ("W.C", Long_Long_Integer (W.C));
      Val ("W.D lo", Long_Long_Integer (W.D mod 2**32));
   end;

   --  Validity and default values

   declare
      C : Checked_BE;
      D : Checked_BE := (F => Small_Float (Ident (99)), I => 1000,
                         C => Blue, W => 1);
   begin
      Dump ("C", C'Address, 88);
      Bool ("C.F'Valid", C.F'Valid);
      Bool ("C.I'Valid", C.I'Valid);
      Bool ("C.C'Valid", C.C'Valid);
      Bool ("D.F'Valid", D.F'Valid);
      Bool ("D.I'Valid", D.I'Valid);
      Bool ("D.C'Valid", D.C'Valid);
      Put_Line ("D.C = " & D.C'Image & Color'Pos (D.C)'Image);
      Put_Line ("C.C = " & Color'Image (Color'Succ (C.C)));

      declare
         B : constant Bytes4 := To_B4 (D.F);
         E : constant Bytes4 := To_B4 (Float (D.F) + 1.0);
      begin
         Bool ("bytes of D.F", B = To_B4 (Small_Float'(99.0)));
         Bool ("bytes of D.F + 1", E = To_B4 (Float'(100.0)));
         Bool ("bits of C.F", To_U32 (Float (C.F)) = To_U32 (12.5));
      end;

      D.C := Color'Val (Ident (0));
      D.F := D.F / 2.0;
      D.I := D.I - 2000;
      Dump ("D", D'Address, 88);
      Bool ("C = D", C = D);
      C := D;
      Bool ("C = D", C = D);
   end;

   --  Addresses

   Bool ("G_Addr.A", G_Addr.A = Target'Address);
   Val ("G_Addr.N", Long_Long_Integer (G_Addr.N));
   Bool ("G_Addrs (1)", G_Addrs (1) = Target'Address);
   Bool ("G_Addrs (2)", G_Addrs (2) = Null_Address);

   declare
      Mem  : Bytes8 with Address => G_Addr'Address, Import;
      Nat  : constant Bytes8 := To_B8 (Target'Address);
      Same : Boolean := True;
   begin
      for J in Mem'Range loop
         Same := Same and then Mem (J) = Nat (9 - J);
      end loop;

      Bool ("G_Addr bytes", Same);
   end;

   --  Complex numbers

   declare
      A : Cplx_Arr_BE := ((1.0, 2.0), (3.0, -4.0), (0.5, 0.25));
      R : Cplx_Rec_BE := (N => 16#0102#, Z => (Float (Ident (7)), -8.0));
      Z : Complex;
   begin
      Dump ("A", A'Address, 192);
      Dump ("R.Z", R.Z'Address, 64);
      A (Ident (1)) := A (3);
      Z := A (2);
      Conj (Z);
      A (3) := Z;
      Conj (A (Ident (2)));
      R.Z := A (2);
      Conj (R.Z);
      R.Z.Re := R.Z.Re + A (1).Im;
      Dump ("A", A'Address, 192);
      Dump ("R.Z", R.Z'Address, 64);
      Val ("Norm1 (A (2)) * 4", Long_Long_Integer (Norm1 (A (2)) * 4.0));
      Val ("Norm1 (R.Z) * 4", Long_Long_Integer (Norm1 (R.Z) * 4.0));
      Bool ("A (3) = Z", A (3) = Z);
      Bool ("A (2) = Z", A (2) = Z);
   end;

   --  Nested orders

   declare
      O : Out_BE := Make (16#1122#);
      V : Out_Arr_BE (1 .. Ident (2)) := (others => Make (16#3344#));
      L : In_LE;
   begin
      Dump ("O.X", O.X'Address, 32);
      Dump ("O.L.X", O.L.X'Address, 32);
      Dump ("O.L.A", O.L.A'Address, 32);
      Dump ("O.A", O.A'Address, 32);
      Dump ("O.Y", O.Y'Address, 16);
      L := O.L;
      L.A (Ident (2)) := L.A (1) + 16#100#;
      V (2).L := L;
      V (2).A (1) := V (1).A (2) + V (1).L.A (1);
      V (1) := O;
      V (1).Y := V (2).Y + 1;
      Dump ("V (1).X", V (1).X'Address, 32);
      Dump ("V (1).Y", V (1).Y'Address, 16);
      Dump ("V (2).L.A", V (2).L.A'Address, 32);
      Dump ("V (2).A", V (2).A'Address, 32);
      Val ("V (2).A (1)", Long_Long_Integer (V (2).A (1)));
      Bool ("V (1) = O", V (1) = O);
      Bool ("V (1).L = O.L", V (1).L = O.L);
   end;

   --  24-bit components and packed arrays of records

   declare
      A : A24_BE := (16#010203#, 16#040506#, 16#070809#, 16#0A0B0C#,
                     U24 (Ident (16#0D0E0F#)));
      P : Pairs_BE := (others => (Hi => 16#15#, Lo => 16#2A#));
      Q : Pairs_Small_BE := ((1, 2), (Unsigned_5 (Ident (3)), 4));
   begin
      Dump ("A", A'Address, 120);
      A (Ident (2)) := A (3) + A (5);
      Val ("A (2)", Long_Long_Integer (A (2)));
      Dump ("A", A'Address, 120);

      Dump ("P", P'Address, 60);
      P (Ident (2)) := (Hi => 1, Lo => 2);
      P (4).Lo := P (2).Lo + 16#40#;
      P (5).Hi := Unsigned_5 (Ident (9));
      Dump ("P", P'Address, 60);
      Val ("P (4).Lo", Long_Long_Integer (P (4).Lo));
      Val ("P (5).Hi", Long_Long_Integer (P (Ident (5)).Hi));

      Dump ("Q", Q'Address, 24);
      Q (Ident (1)) := Q (2);
      Q (2).Lo := 16#7F#;
      Dump ("Q", Q'Address, 24);
      Val ("Q (1).Hi", Long_Long_Integer (Q (1).Hi));
      Val ("Q (2).Lo", Long_Long_Integer (Q (Ident (2)).Lo));

      declare
         G : Pairs_Big_BE := (others => (Hi => 3, Lo => 4));
         E : Pair_BE;
      begin
         G (Ident (7)) := Q (1);
         G (8).Lo := 16#55#;
         G (Ident (12)).Hi := G (7).Hi + 16#10#;
         E := G (Ident (8));
         E.Hi := E.Hi + 1;
         G (1) := E;
         Dump ("G", G'Address, 144);
         Val ("G (8).Lo", Long_Long_Integer (G (Ident (8)).Lo));
         Val ("G (12).Hi", Long_Long_Integer (G (12).Hi));
         Bool ("G (1) = E", G (1) = E);

         P (1) := G (Ident (8));
         Val ("P (1).Hi", Long_Long_Integer (P (1).Hi));
         Dump ("P", P'Address, 60);
      end;
   end;

   --  Derived types, slices, concatenation, comparisons, loops

   declare
      B : Base_BE := (16#DEADBEEF#, 16#CAFE#);
      D : Derived_BE := Derived_BE (B);
      W : Words_BE (1 .. Ident (6)) := (1, 2, 3, 4, 5, 16#01020304#);
      X : constant Words_BE := W (2 .. 3) & Rev (W (5 .. 6)) & 16#AABBCCDD#;
      S : Shorts_BE (1 .. 4) := (-1, 2, -300, 4);
      T : Shorts_BE (1 .. 4) := (-1, 2, 300, 4);
      Sum : Integer := 0;
   begin
      D.A := D.A + 1;
      Dump ("D.A", D.A'Address, 32);
      Dump ("D.B", D.B'Address, 16);
      Bool ("B = Base_BE (D)", B = Base_BE (D));
      Dump ("X", X'Address, X'Length * 32);
      W (1 .. 3) := W (4 .. 6);
      W (4 .. 5) := X (X'First .. X'First + 1);
      Dump ("W", W'Address, 192);
      Bool ("S < T", S < T);
      Bool ("S = T", S = T);

      for E of S loop
         E := E * 2;
         Sum := Sum + Integer (E);
      end loop;

      Val ("Sum", Long_Long_Integer (Sum));
      Dump ("S", S'Address, 64);
      Bool ("W (1) in X", (for some E of X => E = W (1)));

      declare
         procedure Up (K : Positive) is
         begin
            W (K) := W (K) + B.A;
            B.B := B.B + 1;
         end Up;
      begin
         Up (Ident (1));
         Up (6);
      end;

      Dump ("W", W'Address, 192);
      Dump ("B.B", B.B'Address, 16);
   end;
end Order2_Check;
