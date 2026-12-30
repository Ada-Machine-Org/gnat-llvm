--  Device registers. Every access must be one load or store of 32 bits: many
--  buses ignore, replicate or refuse a narrower one.

with Interfaces; use Interfaces;
with System;

package Registers is
   type U3 is mod 2 ** 3;

   type Inner is record
      X, Y : U3;
   end record with Size => 6;
   for Inner use record
      X at 0 range 0 .. 2;
      Y at 0 range 3 .. 5;
   end record;

   type Nested is record
      I : Inner;
      Z : Unsigned_8;
      W : Unsigned_16;
   end record with Size => 32, Volatile_Full_Access;
   for Nested use record
      I at 0 range 0 .. 5;
      Z at 0 range 8 .. 15;
      W at 0 range 16 .. 31;
   end record;

   type Low is record
      P : U3;
   end record with Size => 32, Volatile_Full_Access;
   for Low use record
      P at 0 range 0 .. 2;
   end record;

   type Bytes is record
      A, B : Unsigned_8;
   end record with Size => 32, Volatile_Full_Access;
   for Bytes use record
      A at 0 range 0 .. 7;
      B at 0 range 8 .. 15;
   end record;

   type Plain is record
      A, B, C, D : Unsigned_8;
   end record with Size => 32;

   type Peripheral is record
      N : Nested;
      L : Low;
      B : Bytes;
      P : Plain with Volatile_Full_Access;
   end record with Volatile;

   Dev : Peripheral
     with Import, Address => System'To_Address (16#4000_0000#);

   function  Read_Nested return Unsigned_8;
   function  Read_Low return U3;
   function  Read_Byte return Unsigned_8;
   function  Read_Plain return Unsigned_8;
   procedure Write_Nested (V : U3);
   procedure Write_Halfword (V : Unsigned_16);
   procedure Write_Low (V : U3);
   procedure Write_Byte (V : Unsigned_8);
   procedure Write_Plain (V : Unsigned_8);
   procedure Set_Nested (V : U3);
   procedure Set_Low (V : U3);
   procedure Set_Bytes (V : Unsigned_8);
   procedure Set_Plain (V : Unsigned_8);
end Registers;
