--  Constants in the program memory of an AVR: everything that reads them must
--  use LPM, and none of them may need data memory

with Interfaces; use Interfaces;
with System;

package Program_Memory is

   type Words is array (Unsigned_8 range <>) of Unsigned_16;
   type Table is array (Unsigned_8 range 0 .. 99) of Unsigned_16;

   type Rec is record
      A : Unsigned_8;
      B : Unsigned_32;
      C : Words (1 .. 3);
   end record;
   type Recs is array (Unsigned_8 range 1 .. 2) of Rec;

   type Addresses is array (Unsigned_8 range 1 .. 2) of System.Address;

   T : constant Table := (50 => 5050, others => 7)
     with Linker_Section => ".progmem.data";
   R : constant Recs := ((1, 2, (3, 4, 5)), (6, 7, (8, 9, 10)))
     with Linker_Section => ".progmem.data";
   Text : constant String := "flash text"
     with Linker_Section => ".progmem.data";
   Tab : constant Addresses := (Text'Address, T (50)'Address)
     with Linker_Section => ".progmem.data";

   function Element (I : Unsigned_8) return Unsigned_16;
   function Nested (I, J : Unsigned_8) return Unsigned_16;
   function Char (I : Positive) return Character;
   function Overlay (I : Unsigned_8) return Unsigned_16;
   function Address (I : Unsigned_8) return System.Address;
   procedure Copy_Record (I : Unsigned_8; X : out Rec);
   procedure Copy_Loop (X : out Table);
   procedure Copy_Text (X : out String) with Pre => X'Length = Text'Length;

end Program_Memory;
