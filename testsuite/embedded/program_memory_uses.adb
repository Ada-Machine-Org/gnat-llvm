--  Each of these uses would read the data memory at the address that the
--  constant has in the program memory. run.sh compiles it with the lines of
--  one use at a time, which must give an error.

with Interfaces; use Interfaces;
with Program_Memory; use Program_Memory;

procedure Program_Memory_Uses (Res : out Unsigned_16) is
   function Sum (X : Table) return Unsigned_16 with Import;    --  PARAMETER
   function Len (X : String) return Unsigned_16 with Import;   --  STRING
begin
   Res := Sum (T);                                             --  PARAMETER
   Res := Len (Text);                                          --  STRING
end Program_Memory_Uses;
