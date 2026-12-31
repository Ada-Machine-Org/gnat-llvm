--  A tagged type that is not at library level: its external tag has the
--  address of the dispatch table. For addresses of 16 bits, the compiler
--  ended with Program_Error, "exp_disp.adb:5212 explicit raise".

procedure Local_Tagged is
   package P is
      type T is tagged null record;
      procedure Go (X : T) is null;
   end P;
begin
   null;
end Local_Tagged;
