package body Registers is
   function  Read_Nested return Unsigned_8 is (Dev.N.Z);
   function  Read_Low return U3 is (Dev.L.P);
   function  Read_Byte return Unsigned_8 is (Dev.B.B);
   function  Read_Plain return Unsigned_8 is (Dev.P.C);

   procedure Write_Nested (V : U3) is
   begin
      Dev.N.I.Y := V;
   end Write_Nested;

   procedure Write_Halfword (V : Unsigned_16) is
   begin
      Dev.N.W := V;
   end Write_Halfword;

   procedure Write_Low (V : U3) is
   begin
      Dev.L.P := V;
   end Write_Low;

   procedure Write_Byte (V : Unsigned_8) is
   begin
      Dev.B.B := V;
   end Write_Byte;

   procedure Write_Plain (V : Unsigned_8) is
   begin
      Dev.P.C := V;
   end Write_Plain;

   procedure Set_Nested (V : U3) is
   begin
      Dev.N := (I => (V, 1), Z => 2, W => 3);
   end Set_Nested;

   procedure Set_Low (V : U3) is
   begin
      Dev.L := (P => V);
   end Set_Low;

   procedure Set_Bytes (V : Unsigned_8) is
   begin
      Dev.B := (A => V, B => 1);
   end Set_Bytes;

   procedure Set_Plain (V : Unsigned_8) is
   begin
      Dev.P := (A => V, others => 0);
   end Set_Plain;
end Registers;
