package body Order2_Pkg is

   procedure Conj (Z : in out Complex) is
   begin
      Z.Im := -Z.Im;
   end Conj;

   function Rev (W : Words_BE) return Words_BE is
      R : Words_BE (W'Range);
   begin
      for J in W'Range loop
         R (J) := W (W'Last - (J - W'First));
      end loop;

      return R;
   end Rev;

   function Make (N : U16) return Out_BE is
   begin
      return (X => U32 (N) * 16#10001#,
              L => (X => U32 (N) + 16#AA000000#, A => (N, N + 1)),
              A => (N + 2, N + 3),
              Y => N + 4);
   end Make;

   procedure Set_Reg (R : in out Reg_BE; Count : S12) is
   begin
      R.Count := Count;
      R.Enable := not R.Enable;
   end Set_Reg;

end Order2_Pkg;
