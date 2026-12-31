--  Records with Volatile_Full_Access: assignments to parts of nested
--  components were lost, and records with gaps were not loaded and stored as a
--  whole. testsuite/embedded checks the width of the accesses.

with Ada.Text_IO;  use Ada.Text_IO;
with Interfaces;   use Interfaces;

procedure Full_Access_Check is
   type U2 is mod 2 ** 2;
   type U3 is mod 2 ** 3;
   type U4 is mod 2 ** 4;

   type Inner is record
      X, Y : U3;
   end record with Size => 6;
   for Inner use record
      X at 0 range 0 .. 2;
      Y at 0 range 3 .. 5;
   end record;

   type Nibbles is array (0 .. 1) of U4 with Pack, Size => 8;

   type Nested is record
      I : Inner;
      R : U2;
      N : Nibbles;
      W : Unsigned_16;
   end record with Size => 32, Volatile_Full_Access;
   for Nested use record
      I at 0 range 0 .. 5;
      R at 0 range 6 .. 7;
      N at 0 range 8 .. 15;
      W at 0 range 16 .. 31;
   end record;

   type Low is record
      P : U3;
   end record with Size => 32, Volatile_Full_Access;
   for Low use record
      P at 0 range 0 .. 2;
   end record;

   type Middle is record
      A : Unsigned_8;
      B : Unsigned_8;
   end record with Size => 32, Volatile_Full_Access;
   for Middle use record
      A at 0 range 0 .. 7;
      B at 0 range 16 .. 23;
   end record;

   --  The aspect on the object instead of the type

   type Plain is record
      A : Unsigned_8;
      B : Unsigned_8;
      C : Unsigned_16;
   end record with Size => 32;

   W1, W2, W3, W4 : aliased Unsigned_32 := 0;

   N : Nested with Import, Address => W1'Address;
   L : Low    with Import, Address => W2'Address;
   M : Middle with Import, Address => W3'Address;
   O : Plain  with Import, Volatile_Full_Access, Address => W4'Address;

   Failed : Boolean := False;

   procedure Check (What : String; Got, Expected : Unsigned_32) is
   begin
      if Got /= Expected then
         Put_Line (What & ":" & Got'Image & ", expected" & Expected'Image);
         Failed := True;
      end if;
   end Check;

   procedure Set (X : out U3; To : U3) is
   begin
      X := To;
   end Set;

   procedure Add (X : in out Unsigned_8) is
   begin
      X := X + 1;
   end Add;

begin
   W1 := 16#FFFF_FFFF#;
   N.I.Y := 2;
   Check ("nested component", W1, 16#FFFF_FFD7#);
   N.I := (X => 1, Y => 5);
   Check ("inner record", W1, 16#FFFF_FFE9#);
   N.N (1) := 3;
   Check ("element of packed array", W1, 16#FFFF_3FE9#);
   N.W := 16#1234#;
   Check ("aligned component", W1, 16#1234_3FE9#);
   Set (N.I.X, 6);
   Check ("out parameter", W1, 16#1234_3FEE#);
   N := (I => (X => 7, Y => 0), R => 2, N => (4, 5), W => 9);
   Check ("aggregate", W1, 16#0009_5487#);
   Check ("read", Unsigned_32 (N.I.X) + Unsigned_32 (N.N (1)), 12);

   W2 := 16#FFFF_FFFF#;
   L.P := 2;
   Check ("low bits", W2, 16#FFFF_FFFA#);
   Check ("read of low bits", Unsigned_32 (L.P), 2);
   Set (L.P, 5);
   Check ("out parameter, low bits", W2, 16#FFFF_FFFD#);

   W3 := 16#8877_6655#;
   M.B := 16#AB#;
   Check ("byte after a gap", W3, 16#88AB_6655#);
   Add (M.A);
   Check ("in out parameter", W3, 16#88AB_6656#);

   W4 := 16#8877_6655#;
   O.B := 1;
   Check ("aspect of the object", W4, 16#8877_0155#);
   Add (O.A);
   Check ("in out parameter, object", W4, 16#8877_0156#);

   if not Failed then
      Put_Line ("full_access_check: PASS");
   end if;
end Full_Access_Check;
