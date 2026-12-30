--  Objects whose scalars are stored in the reverse storage order: plain and
--  bit-field components, nested and mixed orders, arrays, bit-packed arrays,
--  discriminants and variants, tagged types, parameters, renamings and
--  unchecked conversions. Prints the bytes of the objects and the values
--  read back; order1_check.out is what GNAT (GCC 15.2) prints.

with Ada.Text_IO;              use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with System;                   use System;
with System.Storage_Elements;  use System.Storage_Elements;
with Order1_Pkg;                  use Order1_Pkg;

procedure Order1_Check is

   Hex : constant String := "0123456789abcdef";

   procedure Dump (Name : String; A : Address; Bits : Natural) is
      Len : constant Storage_Offset := Storage_Offset ((Bits + 7) / 8);
      Mem : Storage_Array (1 .. Len);
      for Mem'Address use A;
      pragma Import (Ada, Mem);
   begin
      Put (Name & " :");
      for B of Mem loop
         Put (' ' & Hex (Natural (B) / 16 + 1) & Hex (Natural (B) mod 16 + 1));
      end loop;
      New_Line;
   end Dump;

   procedure Val (Name : String; V : Long_Long_Integer) is
   begin
      Put_Line (Name & " =" & V'Image);
   end Val;

   function Ident (X : Integer) return Integer is
   begin
      return X;
   end Ident;
   pragma No_Inline (Ident);

   type Bytes4 is array (1 .. 4) of Storage_Element;
   type Rec4_BE is record
      H, L : U16;
   end record;
   for Rec4_BE'Bit_Order use High_Order_First;
   for Rec4_BE'Scalar_Storage_Order use High_Order_First;

   function To_Rec  is new Ada.Unchecked_Conversion (U32, Rec4_BE);
   function To_U32  is new Ada.Unchecked_Conversion (Rec4_BE, U32);
   function To_Rec  is new Ada.Unchecked_Conversion (Float, Rec4_BE);
   function To_Flt  is new Ada.Unchecked_Conversion (Rec4_BE, Float);
   function To_Arr  is new Ada.Unchecked_Conversion (Long_Float, Flt_Arr_BE);
   function To_Rec  is new Ada.Unchecked_Conversion (Bytes4, Rec4_BE);
   function To_B4   is new Ada.Unchecked_Conversion (Rec4_BE, Bytes4);
   function To_PA   is new Ada.Unchecked_Conversion (U32, PA32);
   function To_U32  is new Ada.Unchecked_Conversion (PA32, U32);
   function To_PA   is new Ada.Unchecked_Conversion (Bytes4, PA32);
   function To_B4   is new Ada.Unchecked_Conversion (PA32, Bytes4);
   function To_Arr4 is new Ada.Unchecked_Conversion (U64, Arr2_BE);

   P : Plain_BE := G_Plain;
   B : Bits_BE  := G_Bits;
   O : Outer_BE;
   M : Mixed_BE;
   N : Mixed_LE;
   Pad : Padded_BE;
   A : Arr_BE;
   A2 : Arr2_BE;
   RA : Rec_Arr;

begin
   --  Plain record

   Dump ("G_Plain.A", G_Plain.A'Address, 16);
   Dump ("G_Plain.B", G_Plain.B'Address, 32);
   Dump ("G_Plain.C", G_Plain.C'Address, 64);
   Dump ("G_Plain.F", G_Plain.F'Address, 32);
   Dump ("G_Plain.D", G_Plain.D'Address, 64);
   Dump ("G_Plain.E", G_Plain.E'Address, 16);
   Dump ("G_Plain.X", G_Plain.X'Address, 32);
   Val ("P.A", Long_Long_Integer (P.A));
   Val ("P.B", Long_Long_Integer (P.B));
   Val ("P.C/3", Long_Long_Integer (P.C / 3));
   Val ("P.F*4", Long_Long_Integer (P.F * 4.0));
   Val ("P.D*4", Long_Long_Integer (P.D * 4.0));
   Val ("P.E", Color'Pos (P.E));
   Val ("P.X*8", Long_Long_Integer (P.X * 8));
   P.P := G_Target'Access;
   P.P.all := P.P.all + 1;
   Val ("Target", Long_Long_Integer (G_Target));
   P.A := P.A + 1;
   P.B := U32 (Ident (16#01020304#));
   P.C := P.C xor 16#FF#;
   P.F := Float (Ident (3)) / 4.0;
   P.D := Long_Float (Ident (-7)) / 8.0;
   P.E := Color'Succ (Red);
   P.X := P.X - Fix (Ident (1));
   Dump ("P.A", P.A'Address, 16);
   Dump ("P.B", P.B'Address, 32);
   Dump ("P.C", P.C'Address, 64);
   Dump ("P.F", P.F'Address, 32);
   Dump ("P.D", P.D'Address, 64);
   Dump ("P.E", P.E'Address, 16);
   Dump ("P.X", P.X'Address, 32);
   Put_Line ("P = G_Plain: " & Boolean'Image (P = G_Plain));
   P := G_Plain;
   Put_Line ("P = G_Plain: " & Boolean'Image (P = G_Plain));

   --  Bitfields

   Dump ("G_Bits", G_Bits'Address, 56);
   Dump ("B", B'Address, 56);
   Val ("B.A", Long_Long_Integer (B.A));
   Val ("B.B", Long_Long_Integer (B.B));
   Val ("B.C", Long_Long_Integer (B.C));
   Val ("B.D", Boolean'Pos (B.D));
   Val ("B.E", Long_Long_Integer (B.E));
   Val ("B.F", Long_Long_Integer (B.F));
   B.A := B3 (Ident (2));
   B.B := B5 (Ident (30));
   B.C := B12 (Ident (16#123#));
   B.D := Ident (0) = 1;
   B.E := U32 (Ident (16#0BADF00D#));
   B.F := B3 (Ident (1));
   Dump ("B", B'Address, 56);
   B := (A => B3 (Ident (7)), B => 0, C => 16#FFF#, D => True,
         E => 16#80000001#, F => B3 (Ident (4)));
   Dump ("B", B'Address, 56);
   Val ("B.E", Long_Long_Integer (B.E));

   --  Nested bitfield record

   O := (A => 5, I => (X => 21, Y => 16#9A5#, Z => 3), B => 17,
         N => 16#C0DE#, T => 2, U => True);
   Dump ("O", O'Address, 48);
   Val ("O.I.X", Long_Long_Integer (O.I.X));
   Val ("O.I.Y", Long_Long_Integer (O.I.Y));
   Val ("O.I.Z", Long_Long_Integer (O.I.Z));
   Val ("O.N", Long_Long_Integer (O.N));
   O.I.Y := B12 (Ident (16#5A9#));
   O.I.Z := B3 (Ident (6));
   Dump ("O", O'Address, 48);
   declare
      I : Inner_BE := O.I;
   begin
      Dump ("I", I'Address, 20);
      Val ("I.X", Long_Long_Integer (I.X));
      Val ("I.Y", Long_Long_Integer (I.Y));
      Val ("I.Z", Long_Long_Integer (I.Z));
      I.X := B5 (Ident (10));
      O.I := I;
      Dump ("O", O'Address, 48);
   end;

   --  Mixed orders

   M := (H => 16#01020304#, L => (V => 16#05060708#, W => 16#090A#),
         T => 16#0B0C#);
   Dump ("M.H", M.H'Address, 32);
   Dump ("M.L.V", M.L.V'Address, 32);
   Dump ("M.L.W", M.L.W'Address, 16);
   Dump ("M.T", M.T'Address, 16);
   M.L.V := M.L.V + U32 (Ident (1));
   M.T := U16 (M.L.W);
   Dump ("M.H", M.H'Address, 32);
   Dump ("M.L.V", M.L.V'Address, 32);
   Dump ("M.L.W", M.L.W'Address, 16);
   Dump ("M.T", M.T'Address, 16);
   N := (H => 16#01020304#, L => (V => 16#05060708#, W => 16#090A#),
         T => 16#0B0C#);
   Dump ("N.H", N.H'Address, 32);
   Dump ("N.L.V", N.L.V'Address, 32);
   Dump ("N.L.W", N.L.W'Address, 16);
   Dump ("N.T", N.T'Address, 16);
   N.L := Small;
   N.H := N.L.V;
   Dump ("N.H", N.H'Address, 32);
   Dump ("N.L.V", N.L.V'Address, 32);
   Dump ("N.L.W", N.L.W'Address, 16);
   Dump ("N.T", N.T'Address, 16);
   Val ("Small.V", Long_Long_Integer (U32'(Small.V)));
   Val ("Small.W", Long_Long_Integer (U16'(Small.W)));
   M.L := In_LE'(V => N.L.V, W => N.L.W);
   Dump ("M.H", M.H'Address, 32);
   Dump ("M.L.V", M.L.V'Address, 32);
   Dump ("M.L.W", M.L.W'Address, 16);
   Dump ("M.T", M.T'Address, 16);

   --  Padded scalar

   Pad := (I => Ident (-2), J => 16#1234#);
   Dump ("Pad.I", Pad.I'Address, 64);
   Dump ("Pad.J", Pad.J'Address, 32);
   Pad.I := Pad.I * 3;
   Val ("Pad.I", Long_Long_Integer (Pad.I));
   Val ("Pad.J", Long_Long_Integer (Pad.J));

   --  Arrays

   Dump ("G_Arr", G_Arr'Address, 128);
   A := G_Arr;
   for J in A'Range loop
      A (J) := A (J) + U32 (Ident (J));
   end loop;
   Dump ("A", A'Address, 128);
   A := Make_Arr (16#00FF00FE#);
   Dump ("A", A'Address, 128);
   Val ("Make_Arr(2)", Long_Long_Integer (Make_Arr (16#10#) (2)));
   A (2 .. 3) := A (3 .. 4);
   Dump ("A", A'Address, 128);
   A := (others => 16#01020304#);
   Dump ("A", A'Address, 128);
   A := (others => 0);
   A (Ident (4)) := 16#CAFE#;
   Dump ("A", A'Address, 128);
   A2 := ((1, 2, 3), (16#102#, 16#304#, 16#506#));
   Dump ("A2", A2'Address, 96);
   A2 (Ident (2), Ident (1)) := A2 (1, 3) + A2 (2, 3);
   Dump ("A2", A2'Address, 96);
   declare
      D : Dyn_BE (1 .. Ident (5)) := (others => 16#01000002#);
      W : WStr_BE (1 .. Ident (3));
      F : Flt_Arr_BE := (1.0, Long_Float (Ident (-3)));
   begin
      for J in W'Range loop
         W (J) := Wide_Character'Val (Ident (16#1040#) + J);
      end loop;

      D (Ident (2)) := 16#A0B0C0D0#;
      Dump ("D", D'Address, 160);
      Val ("Sum (D)", Long_Long_Integer (Sum (D)));
      Val ("Sum (D(2..3))", Long_Long_Integer (Sum (D (2 .. 3))));
      Dump ("W", W'Address, 48);
      W (2) := 'A';
      Dump ("W", W'Address, 48);
      Put_Line ("W(3) = " & Wide_Character'Image (W (3)));
      Dump ("F", F'Address, 128);
      Val ("F sum", Long_Long_Integer (F (1) + F (2)));
   end;
   RA := (others => Small);
   RA (Ident (2)).W := RA (1).W + 1;
   for J in RA'Range loop
      Dump ("RA.V", RA (J).V'Address, 32);
      Dump ("RA.W", RA (J).W'Address, 16);
   end loop;

   --  Parameters

   Bump (G_Arr (1));
   Bump (P.B);
   C_Bump (G_Arr (2));
   C_Bump (P.B);
   Dump ("G_Arr", G_Arr'Address, 128);
   Dump ("P.A", P.A'Address, 16);
   Dump ("P.B", P.B'Address, 32);

   --  Renamings

   G_Ren := G_Ren + 1;
   G_Ren2 := G_Ren2 + 1;
   Val ("G_Ren", Long_Long_Integer (G_Ren));
   Val ("G_Ren2", Long_Long_Integer (G_Ren2));
   declare
      R1 : U32 renames A (Ident (4));
      R2 : U16 renames RA (Ident (3)).W;
   begin
      R1 := R1 + 1;
      R2 := R2 + 1;
      Val ("R1", Long_Long_Integer (R1));
      Val ("R2", Long_Long_Integer (R2));
   end;
   Dump ("G_Arr", G_Arr'Address, 128);
   Dump ("G_Plain.A", G_Plain'Address, 16);
   G_Ren3 := G_Ren3 + 16#100#;
   Val ("G_Ren3", Long_Long_Integer (G_Ren3));
   G_Ren4 := G_Ren4 * 2.0;
   Val ("G_Ren4", Long_Long_Integer (G_Ren4 * 4.0));
   Dump ("G_Arr", G_Arr'Address, 128);
   Dump ("G_Plain.D", G_Plain.D'Address, 64);

   --  Wide scalars

   declare
      W : Big_BE := (Q => 16#0102030405060708090A0B0C0D0E0F10#,
                     S => Short_Integer (Ident (-2)));
   begin
      Dump ("W.Q", W.Q'Address, 128);
      Dump ("W.S", W.S'Address, 16);
      W.Q := W.Q + 1;
      W.S := W.S - 1;
      Val ("W.Q mod", Long_Long_Integer (W.Q mod 2**32));
      Val ("W.S", Long_Long_Integer (W.S));
      Dump ("W.Q", W.Q'Address, 128);
   end;

   --  Bit-packed arrays

   Dump ("G_PA27", G_PA27'Address, 32);
   Dump ("C_PA27", C_PA27'Address, 32);
   Val ("G_PA27 (2)", Long_Long_Integer (G_PA27 (Ident (2))));
   Val ("C_PA27 (2)", Long_Long_Integer (C_PA27 (Ident (2))));
   G_PA27 (Ident (1)) := 16#155#;
   G_PA27 (3) := C_PA27 (1);
   Dump ("G_PA27", G_PA27'Address, 32);
   Dump ("G_PA32", G_PA32'Address, 32);
   G_PA32 (Ident (8)) := 7;
   Dump ("G_PA32", G_PA32'Address, 32);
   declare
      L27 : PA27 := (others => Nine (Ident (16#111#)));
      LB  : PA_Bool := (others => False);
      Big : PA_Big;
      BB  : PA_Big_Bool := (others => False);
      WL  : With_PA_LE := (K => 16#0102#, A => G_PA32, M => 16#0304#);
      WB  : With_PA_BE := (K => 16#0102#, A => G_PA32, M => 16#0304#);
   begin
      L27 (Ident (2)) := 3;
      Dump ("L27", L27'Address, 32);
      Put_Line ("L27 = G_PA27: " & Boolean'Image (L27 = G_PA27));
      L27 := G_PA27;
      Put_Line ("L27 = G_PA27: " & Boolean'Image (L27 = G_PA27));
      LB (Ident (1)) := True;
      LB (Ident (11)) := True;
      Dump ("LB", LB'Address, 16);
      for J in Big'Range loop
         Big (J) := B12 (J * 16#101# mod 16#1000#);
      end loop;
      Dump ("Big", Big'Address, 240);
      Val ("Big (7)", Long_Long_Integer (Big (Ident (7))));
      BB (Ident (3)) := True;
      BB (Ident (70)) := True;
      BB (100) := True;
      Dump ("BB", BB'Address, 104);
      Put_Line ("BB (70) = " & Boolean'Image (BB (Ident (70))));
      Dump ("WL.K", WL.K'Address, 16);
      Dump ("WL.A", WL.A'Address, 32);
      Dump ("WL.M", WL.M'Address, 16);
      Dump ("WB.K", WB.K'Address, 16);
      Dump ("WB.A", WB.A'Address, 32);
      Dump ("WB.M", WB.M'Address, 16);
      WL.A (Ident (2)) := 5;
      WB.A (Ident (2)) := 5;
      Val ("WL.A (3)", Long_Long_Integer (WL.A (Ident (3))));
      Val ("WB.A (3)", Long_Long_Integer (WB.A (Ident (3))));
      Dump ("WL.K", WL.K'Address, 16);
      Dump ("WL.A", WL.A'Address, 32);
      Dump ("WL.M", WL.M'Address, 16);
      Dump ("WB.K", WB.K'Address, 16);
      Dump ("WB.A", WB.A'Address, 32);
      Dump ("WB.M", WB.M'Address, 16);
   end;

   --  Discriminants and variants

   declare
      D1 : Disc_BE (3, True);
      D2 : Disc_BE := (N => 1, Kind => False, Pre => 16#01020304#,
                       Data => (1 => 16#05060708#), Post => 16#090A#,
                       F => 2.0, G => 16#0B0C#);
   begin
      D1.Pre := 16#F1F2F3F4#;
      D1.Data := (1, 2, 16#03040506#);
      D1.Post := 16#A1A2#;
      D1.I := Ident (-3);
      Val ("D1.N", Long_Long_Integer (D1.N));
      Val ("D1.Data (3)", Long_Long_Integer (D1.Data (Ident (3))));
      Val ("D1.Post", Long_Long_Integer (D1.Post));
      Val ("D1.I", Long_Long_Integer (D1.I));
      Val ("D1'Size", Long_Long_Integer (Integer'(D1'Size)));
      Val ("D2.G", Long_Long_Integer (D2.G));
      Val ("D2.F*2", Long_Long_Integer (D2.F * 2.0));
      D2 := D1;
      Val ("D2.N", Long_Long_Integer (D2.N));
      Val ("D2.Post", Long_Long_Integer (D2.Post));
      Val ("D2.I", Long_Long_Integer (D2.I));
   end;

   --  Tagged types

   declare
      T1 : Tag_BE := (A => 16#01020304#);
      T2 : Tag2_BE := (A => 16#01020304#, B => 16#0506#);
      procedure Show (T : Tag_BE'Class) is
      begin
         Val ("Get", Long_Long_Integer (T.Get));
      end Show;
   begin
      Show (T1);
      Show (T2);
      Dump ("T2.A", T2.A'Address, 32);
      Dump ("T2.B", T2.B'Address, 16);
   end;

   --  Unchecked conversions

   declare
      R  : Rec4_BE := To_Rec (U32'(16#01020304#));
      V  : U32     := U32 (Ident (16#0A0B0C0D#));
      R2 : Rec4_BE := To_Rec (V);
      R3 : Rec4_BE := To_Rec (Float (Ident (3)));
      B4 : Bytes4  := (1, 2, 3, 4);
      PA : PA32    := To_PA (V);
      FA : Flt_Arr_BE;
   begin
      Dump ("R", R'Address, 32);
      Dump ("R2", R2'Address, 32);
      Val ("To_U32 (R2)", Long_Long_Integer (To_U32 (R2)));
      Val ("To_U32 (agg)", Long_Long_Integer (To_U32 (Rec4_BE'(H => 1, L => 2))));
      Dump ("R3", R3'Address, 32);
      Val ("To_Flt (R3)", Long_Long_Integer (To_Flt (R3)));
      R := To_Rec (B4);
      Val ("R.H", Long_Long_Integer (R.H));
      B4 := To_B4 (R2);
      Dump ("B4", B4'Address, 32);
      Dump ("PA", PA'Address, 32);
      Val ("PA (1)", Long_Long_Integer (PA (Ident (1))));
      Val ("To_U32 (PA)", Long_Long_Integer (U32'(To_U32 (PA))));
      B4 := (16#12#, 16#34#, 16#56#, 16#78#);
      PA := To_PA (B4);
      Val ("PA (2)", Long_Long_Integer (PA (Ident (2))));
      B4 := To_B4 (PA);
      Dump ("B4", B4'Address, 32);
   end;
end Order1_Check;
