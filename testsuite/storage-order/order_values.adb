--  Two cases that are checked against the values that the language requires
--  and not against GNAT (GCC), which, as of GCC 15, reads back something else
--  than what was written:
--   * a wide string literal for an array with the reverse storage order
--   * a scalar component with the reverse storage order as the actual of an
--     "out" parameter of a subprogram with convention C

with Ada.Text_IO; use Ada.Text_IO;
with Order1_Pkg;  use Order1_Pkg;

procedure Order_Values is
   W : WStr_BE (1 .. 3) := "xYz";
   P : Plain_BE := G_Plain;
begin
   C_Set (P.A, 16#7788#);
   Put_Line ("W (3) = " & Wide_Character'Image (W (3)));
   Put_Line ("G_WStr (1) = " & Wide_Character'Image (G_WStr (1)));
   Put_Line ("W = xYz: " & Boolean'Image (W = ('x', 'Y', 'z')));
   Put_Line ("G_WStr = AbC: " & Boolean'Image (G_WStr = ('A', 'b', 'C')));
   Put_Line ("P.A =" & U16'Image (P.A));
   Put_Line ("P.B unchanged: " & Boolean'Image (P.B = G_Plain.B));
end Order_Values;
