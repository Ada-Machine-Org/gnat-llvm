--  An allocator that finds no memory raises Storage_Error, and the handler may
--  be in the same subprogram. The compiler declared the allocation routine as
--  one that raises nothing, so it dropped the handler and the exception ended
--  the program.
with Ada.Text_IO; use Ada.Text_IO;
procedure Alloc_Check is
   type Bytes is array (Long_Integer range <>) of Character;
   type Bytes_Access is access Bytes;

   Count : Long_Integer := Long_Integer'Last / 4 with Volatile;
   --  More than an address space has

   P       : Bytes_Access;
   Handled : Boolean := False;
begin
   begin
      P := new Bytes (1 .. Count);
   exception
      when Storage_Error => Handled := True;
   end;
   Put_Line ("Alloc_Check: "
             & (if Handled and then P = null then "PASS" else "FAIL"));
end Alloc_Check;
