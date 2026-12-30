--  An allocation needs a check that its size can be expressed only if the type
--  has objects of such a size. See ../regressions/size_wrap_check.adb.
package Alloc_Check is
   type Count is range 0 .. 2 ** 31 - 1;
   subtype Small is Count range 0 .. 10;
   type Numbers is array (Count range <>) of Integer;

   type Small_Row (N : Small) is record
      Data : Numbers (1 .. N);
   end record;
   type Small_Access is access Small_Row;

   type Row (N : Count) is record
      Data : Numbers (1 .. N);
   end record;
   type Row_Access is access Row;

   function New_Small (N : Small) return Small_Access is (new Small_Row (N))
     with Export, Convention => C, External_Name => "new_small";
   function New_Row (N : Count) return Row_Access is (new Row (N))
     with Export, Convention => C, External_Name => "new_row";
end Alloc_Check;
