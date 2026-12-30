--  The stack pointer in an exception handler: what a call took for its
--  arguments and what a block took for an object of dynamic size has to be
--  given back. The fault between two calls checks that this also holds for an
--  exception from a signal handler, where registers have another use.

with Ada.Text_IO;             use Ada.Text_IO;
with System.Storage_Elements; use System.Storage_Elements;

procedure Handler_Stack_Check is

   Lost : exception;

   type Int_Ptr is access all Integer;

   In_Reg      : Integer := 1 with Volatile;
   Sink        : Integer := 0 with Volatile;
   Size        : Natural := 20 with Volatile;
   Count       : Natural := 0;
   First, Last : Integer_Address := 0;
   Good        : Boolean := True;

   procedure Raises
     (A, B, C, D, E, F, G, H, I, J, K : Integer; S : String; Really : Boolean)
     with No_Inline;

   procedure Raises
     (A, B, C, D, E, F, G, H, I, J, K : Integer; S : String; Really : Boolean)
   is
      Mark : Integer with Volatile;
   begin
      Mark := A + B + C + D + E + F + G + H + I + J + K;
      Last := To_Integer (Mark'Address);
      if First = 0 then
         First := Last;
      end if;
      Good := Good and then Mark = 66 and then (for all X of S => X = 'x');
      if Really then
         raise Lost;
      end if;
   end Raises;

   procedure Inner (N : Natural) with No_Inline;

   procedure Inner (N : Natural) is
   begin
      for Round in 1 .. 50 loop
         begin
            declare
               Text : constant String (1 .. N) := (others => 'x');
            begin
               Raises (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, Text, True);
            end;
         exception
            when Lost => Count := Count + 1;
         end;
      end loop;
   end Inner;

   procedure Fault (N : Natural; P : Int_Ptr) with No_Inline;

   procedure Fault (N : Natural; P : Int_Ptr) is
      pragma Suppress (Access_Check);
      Text : constant String (1 .. N) := (others => 'x');
      A, B, C, D, E, F, G, H, I, J, K, L : Integer;
   begin
      Raises (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, Text, False);
      if In_Reg = 1 then
         A := In_Reg; B := In_Reg; C := In_Reg; D := In_Reg;
         E := In_Reg; F := In_Reg; G := In_Reg; H := In_Reg;
         I := In_Reg; J := In_Reg; K := In_Reg; L := In_Reg;
         Sink := P.all;
         Sink := A; Sink := B; Sink := C; Sink := D;
         Sink := E; Sink := F; Sink := G; Sink := H;
         Sink := I; Sink := J; Sink := K; Sink := L;
      end if;
      Raises (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, Text, False);
   exception
      when others => Count := Count + 1;
   end Fault;

begin
   Inner (Size);
   Good  := Good and then Count = 50 and then First = Last;
   Count := 0;
   for Round in 1 .. 3 loop
      Fault (Size, null);
   end loop;
   Good := Good and then Count = 3;
   Put_Line ("handler_stack_check: " & (if Good then "PASS" else "FAIL"));
end Handler_Stack_Check;
