--  The C type double of avr-gcc has 32 bits, and Long_Float is that type. Its
--  attributes were those of a type of 64 bits.
package Avr_Float is
   pragma Compile_Time_Error
     (Long_Float'Size /= 32 or else Long_Float'Digits /= 6
      or else Long_Float'Machine_Mantissa /= 24
      or else Long_Float'Machine_Emax /= 128,
      "Long_Float has wrong attributes");

   function Last return Long_Float is (Long_Float'Last);
end Avr_Float;
