package body Program_Memory is

   function Element (I : Unsigned_8) return Unsigned_16 is (T (I));

   function Nested (I, J : Unsigned_8) return Unsigned_16 is (R (I).C (J));

   function Char (I : Positive) return Character is (Text (I));

   function Overlay (I : Unsigned_8) return Unsigned_16 is
      X : Unsigned_16 with Import, Address => T (I)'Address;
   begin
      return X;
   end Overlay;

   function Address (I : Unsigned_8) return System.Address is (Tab (I));

   procedure Copy_Record (I : Unsigned_8; X : out Rec) is
   begin
      X := R (I);
   end Copy_Record;

   --  LLVM makes a copy of the whole from this

   procedure Copy_Loop (X : out Table) is
   begin
      for I in X'Range loop
         X (I) := T (I);
      end loop;
   end Copy_Loop;

   procedure Copy_Text (X : out String) is
   begin
      X := Text;
   end Copy_Text;

end Program_Memory;
