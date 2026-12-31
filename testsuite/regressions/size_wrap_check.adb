--  An object whose size no address can express must raise Storage_Error. The
--  size was computed modulo 2 ** 64, so that a huge object got the memory of a
--  small one, and the program wrote behind it.
with Ada.Containers.Vectors;
with Ada.Text_IO; use Ada.Text_IO;
with System.Pool_Local;
procedure Size_Wrap_Check is
   type Index is range 0 .. 2 ** 62;
   type Numbers is array (Index range <>) of Long_Long_Integer;
   type Row (N : Index) is record
      Data : Numbers (1 .. N);
   end record;
   type Matrix is array (Index range <>, Index range <>) of Long_Long_Integer;
   type Table (M, N : Index) is record
      Data : Matrix (1 .. M, 1 .. N);
      Last : Integer;
   end record;

   Pool : System.Pool_Local.Unbounded_Reclaim_Pool;
   type Row_Access is access Row;
   type Pool_Access is access Row with Storage_Pool => Pool;
   type Numbers_Access is access Numbers;
   type Table_Access is access Table;

   function Id (I : Index) return Index is (I) with No_Inline;

   Errors : Natural := 0;

   procedure Check (OK : Boolean; Name : String) is
   begin
      if not OK then
         Put_Line ("FAIL: " & Name);
         Errors := Errors + 1;
      end if;
   end Check;

   function Raises_Row (N : Index) return Boolean is
      P : Row_Access;
   begin
      P := new Row (N);
      return P = null;
   exception
      when Storage_Error => return True;
   end Raises_Row;

   function Raises_Pool (N : Index) return Boolean is
      P : Pool_Access;
   begin
      P := new Row (N);
      return P = null;
   exception
      when Storage_Error => return True;
   end Raises_Pool;

   function Raises_Array (N : Index) return Boolean is
      P : Numbers_Access;
   begin
      P := new Numbers (1 .. N);
      return P = null;
   exception
      when Storage_Error => return True;
   end Raises_Array;

   function Raises_Table (M, N : Index) return Boolean is
      P : Table_Access;
   begin
      P := new Table (M, N);
      P.Last := 1;
      return P = null;
   exception
      when Storage_Error => return True;
   end Raises_Table;

   --  A handler sees only what a block or subprogram inside of it declares
   function Raises_Object (N : Index) return Boolean is
   begin
      declare
         R : Row (N) with Volatile;
      begin
         return R.N /= N;
      end;
   exception
      when Storage_Error => return True;
   end Raises_Object;

   --  Bounds that the compiler knows

   function Raises_Static return Boolean is
      type Large is new Numbers (1 .. 2 ** 61 + 1);
      type Large_Access is access Large;
      P : Large_Access;
   begin
      P := new Large;
      return P = null;
   exception
      when Storage_Error => return True;
   end Raises_Static;

   function Raises_Static_Object return Boolean is
   begin
      declare
         X : Numbers (1 .. 2 ** 61 + 1);
      begin
         X (1) := Long_Long_Integer (Id (1));
         return X (1) /= 1;
      end;
   exception
      when Storage_Error => return True;
   end Raises_Static_Object;

   --  The number of values of the index type is no value of a size

   type Word is mod 2 ** 64;
   type Bytes is array (Word range <>) of Character;
   type Bytes_Access is access Bytes;

   function Id (W : Word) return Word is (W) with No_Inline;

   function Raises_Bytes (First, Last : Word) return Boolean is
      P : Bytes_Access;
   begin
      P := new Bytes (First .. Last);
      return P = null or else P'First /= First or else P'Last /= Last;
   exception
      when Storage_Error => return True;
   end Raises_Bytes;

   --  An object of this type is never large

   subtype Small is Index range 0 .. 20;
   type Small_Row (N : Small) is record
      Data : Numbers (1 .. N);
   end record;
   type Small_Access is access Small_Row;

   function Raises_Small (N : Small) return Boolean is
      P : constant Small_Access := new Small_Row (N);
   begin
      P.Data := (others => 7);
      return P.N /= N;
   exception
      when Storage_Error => return True;
   end Raises_Small;

   package Vectors is new Ada.Containers.Vectors (Natural, Long_Long_Integer);

begin
   --  8 * (2 ** 61 + 1) is 8 modulo 2 ** 64

   Check (Raises_Row (Id (2 ** 61 + 1)), "record");
   Check (Raises_Pool (Id (2 ** 61 + 1)), "record in a pool");
   Check (Raises_Pool (Id (2 ** 60 + 1)), "record, negative size in a pool");
   Check (Raises_Array (Id (2 ** 61 + 1)), "array");
   Check (Raises_Table (Id (2 ** 31), Id (2 ** 30)), "matrix");
   Check (Raises_Table (Id (2 ** 32 + 1), Id (2 ** 32)), "matrix, length");
   Check (Raises_Object (Id (2 ** 61 + 1)), "object");

   Check (Raises_Static, "static bounds");
   Check (Raises_Static_Object, "object with static bounds");
   Check (Raises_Bytes (Id (0), Id (Word'Last)), "all values of the index");
   Check (Raises_Bytes (Id (1), Id (Word'Last)), "all values but one");
   Check (not Raises_Bytes (Id (Word'Last - 9), Id (Word'Last)), "at the end");
   Check (not Raises_Bytes (Id (5), Id (4)), "null range");
   Check (not Raises_Bytes (Id (9), Id (4)), "superflat range");
   Check (not Raises_Small (Id (Index'(20))), "never large");

   --  One dimension is huge and the other one empty

   Check (not Raises_Table (Id (2 ** 62), Id (0)), "empty matrix");
   Check (not Raises_Table (Id (0), Id (2 ** 62)), "empty matrix, first");

   Check (not Raises_Row (Id (0)), "record without data");
   Check (not Raises_Row (Id (100)), "small record");
   Check (not Raises_Pool (Id (100)), "small record in a pool");
   Check (not Raises_Array (Id (100)), "small array");
   Check (not Raises_Table (Id (3), Id (4)), "small matrix");
   Check (not Raises_Object (Id (100)), "small object");

   declare
      V : Vectors.Vector;
   begin
      for I in Long_Long_Integer range 1 .. 100 loop
         V.Append (I);
      end loop;
      Check (V.Last_Element = 100, "vector");
   end;

   Put_Line ("size wrap check: " & (if Errors = 0 then "PASS" else "FAIL"));
end Size_Wrap_Check;
