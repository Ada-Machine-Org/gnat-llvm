--  Comparisons of unsigned values whose types are subtypes with dynamic
--  bounds. Such a subtype isn't marked as unsigned, so a comparison with a
--  value of another subtype was signed: a range check failed for a value in
--  the range if the bounds were on both sides of the sign bit.

with Ada.Text_IO; use Ada.Text_IO;

procedure Unsigned_Check is

   Failed : Boolean := False;

   generic
      type T is (<>);
      Name : String;
   procedure Check;

   procedure Check is

      generic
         type S is (<>);
      function Convert (X : S'Base) return S;

      function Id (X : T) return T;
      pragma No_Inline (Id);

      procedure Try (X, First, Last : T);
      pragma No_Inline (Try);
      --  Compares and converts X in each way with and without a subtype

      procedure Expect (Good : Boolean; What : String);

      function Convert (X : S'Base) return S is (S (X));

      function Id (X : T) return T is (X);

      procedure Expect (Good : Boolean; What : String) is
      begin
         if not Good then
            Put_Line ("FAILED: " & Name & ", " & What);
            Failed := True;
         end if;
      end Expect;

      procedure Try (X, First, Last : T) is
         subtype Local is T range First .. Last;

         function To_Local is new Convert (Local);

         Px     : constant Long_Long_Long_Integer := T'Pos (X);
         Pf     : constant Long_Long_Long_Integer := T'Pos (First);
         Pl     : constant Long_Long_Long_Integer := T'Pos (Last);
         Inside : constant Boolean := Px >= Pf and then Px <= Pl;
         Raised : Boolean := False;
         Result : T;

      begin
         Expect ((X in Local) = Inside, "in");
         Expect ((X < Local'First) = (Px < Pf), "<");
         Expect ((X >= Local'First) = (Px >= Pf), ">=");
         Expect ((Local'Last > X) = (Pl > Px), ">");
         Expect ((Local'Last <= X) = (Pl <= Px), "<=");

         begin
            Result := To_Local (X);
            Expect (Result = X, "value");
         exception
            when Constraint_Error => Raised := True;
         end;

         Expect (Raised = not Inside, "conversion");

         if First <= Last then
            declare
               A : constant Local := First;
               B : constant Local := Last;
               C : Natural := 0;
            begin
               Expect ((A < B) = (Pf < Pl) and then A <= B,
                       "two of a subtype");
               Expect (Local'Min (A, B) = First
                         and then Local'Max (A, B) = Last, "Min, Max");
               for J in reverse Local loop
                  C := C + 1;
                  exit when C = 3;
               end loop;
               Expect (Long_Long_Long_Integer (C)
                         = Long_Long_Long_Integer'Min (3, Pl - Pf + 1),
                       "loop");
            end;
         end if;
      end Try;

      Lo  : constant T := T'First;
      Hi  : constant T := T'Last;
      Mid : constant T :=
        T'Val ((Long_Long_Long_Integer'(T'Pos (Lo))
                       + T'Pos (Hi)) / 2);

      Values : constant array (1 .. 7) of T :=
        (Lo, T'Succ (Lo), Mid, T'Succ (Mid),
         T'Succ (T'Succ (Mid)), T'Pred (Hi), Hi);

   begin
      for X of Values loop
         for First of Values loop
            for Last of Values loop
               Try (Id (X), Id (First), Id (Last));
            end loop;
         end loop;
      end loop;
   end Check;

   type U8  is mod 2 ** 8;
   type U16 is mod 2 ** 16;
   type U32 is mod 2 ** 32;
   type U64 is mod 2 ** 64;
   type U7  is mod 2 ** 7;
   type M10 is mod 10;
   type Enum is (A, B, C, D, E, F, G, H, I);
   type S8  is range -2 ** 7 .. 2 ** 7 - 1;
   type S64 is range -2 ** 63 .. 2 ** 63 - 1;

   procedure Check_U8   is new Check (U8, "mod 2 ** 8");
   procedure Check_U16  is new Check (U16, "mod 2 ** 16");
   procedure Check_U32  is new Check (U32, "mod 2 ** 32");
   procedure Check_U64  is new Check (U64, "mod 2 ** 64");
   procedure Check_U7   is new Check (U7, "mod 2 ** 7");
   procedure Check_M10  is new Check (M10, "mod 10");
   procedure Check_Char is new Check (Character, "Character");
   procedure Check_Wide is new Check (Wide_Character, "Wide_Character");
   procedure Check_Enum is new Check (Enum, "enumeration");
   procedure Check_S8   is new Check (S8, "8 bits, signed");
   procedure Check_Int  is new Check (Integer, "Integer");
   procedure Check_S64  is new Check (S64, "64 bits, signed");
   procedure Check_Nat  is new Check (Natural, "Natural");

begin
   Check_U8;
   Check_U16;
   Check_U32;
   Check_U64;
   Check_U7;
   Check_M10;
   Check_Char;
   Check_Wide;
   Check_Enum;
   Check_S8;
   Check_Int;
   Check_S64;
   Check_Nat;
   Put_Line ("unsigned_check: " & (if Failed then "FAIL" else "PASS"));
end Unsigned_Check;
