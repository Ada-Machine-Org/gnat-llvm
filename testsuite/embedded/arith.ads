with Interfaces; use Interfaces;

package Arith is
   function Multiply (X, Y : Unsigned_32) return Unsigned_32 is (X * Y);
   function Divide (X, Y : Unsigned_32) return Unsigned_32 is (X / Y);
   function Multiply (X, Y : Float) return Float is (X * Y);

   procedure Dummy;
end Arith;
