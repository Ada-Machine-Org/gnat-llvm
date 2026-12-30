package body Order1_Pkg is

   function Small return In_BE is
   begin
      return (V => 16#A1B2C3D4#, W => 16#E5F6#);
   end Small;

   function Make_Arr (X : U32) return Arr_BE is
   begin
      return (X, X + 1, X + 2, X + 3);
   end Make_Arr;

   procedure Bump (X : in out U32) is
   begin
      X := X + 16#01010101#;
   end Bump;

   procedure C_Bump (X : in out U32) is
   begin
      X := X + 16#01010101#;
   end C_Bump;

   procedure C_Set (X : out U16; V : U16) is
   begin
      X := V;
   end C_Set;

   function Sum (A : Dyn_BE) return U32 is
      S : U32 := 0;
   begin
      for E of A loop
         S := S + E;
      end loop;
      return S;
   end Sum;

end Order1_Pkg;
