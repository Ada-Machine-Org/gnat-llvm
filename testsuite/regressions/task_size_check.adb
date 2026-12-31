--  The size of a task's stack that is defined inside the record of the task
--  (here, the secondary stack, because of the restriction) is an expression
--  with a discriminant. The compiler crashed. embedded/task_size.ads has the
--  same for the stack itself.

pragma Restrictions (No_Implicit_Task_Allocations);

with Ada.Text_IO; use Ada.Text_IO;

procedure Task_Size_Check is

   package Workers is
      task type Worker (Size : Positive)
        with Storage_Size         => 2 ** 16 + Size * 1024,
             Secondary_Stack_Size => 2 * Size * 1024 + 512
      is
         entry Get (Length : out Natural);
      end Worker;
   end Workers;

   package body Workers is

      function Text (N : Positive) return String is ([1 .. N => 'x']);
      --  On the secondary stack

      task body Worker is
         Sum : Natural := 0;
      begin
         for J in 1 .. 100 loop
            Sum := Sum + Text (Size * 1024 + J)'Length;
         end loop;

         accept Get (Length : out Natural) do
            Length := Sum;
         end Get;
      end Worker;
   end Workers;

   A : Workers.Worker (8);
   B : Workers.Worker (64);

   Length_A, Length_B : Natural;

begin
   A.Get (Length_A);
   B.Get (Length_B);

   if Length_A = 100 * 8 * 1024 + 5050
     and then Length_B = 100 * 64 * 1024 + 5050
   then
      Put_Line ("task_size_check: PASS");
   else
      Put_Line ("task_size_check: FAIL" & Length_A'Image & Length_B'Image);
   end if;
end Task_Size_Check;
