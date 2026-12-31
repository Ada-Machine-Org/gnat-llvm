--  The size of a task's stack, which is in the record of the task, is an
--  expression with a discriminant. The compiler ended with an LLVM verifier
--  error, "Referring to an argument in another function!". And it crashed
--  where the size of a record uses a discriminant twice.

package Task_Size is

   task type Fixed with Storage_Size => 16 * 256;

   task type Sized (Size : Positive) with Storage_Size => Size * 256;

   task type Both (Size : Positive)
     with Storage_Size => 2 * Size + 1024, Secondary_Stack_Size => Size * 8;

   task type Square (Size : Positive) with Storage_Size => Size * Size;

   F  : Fixed;
   S1 : Sized (16);
   S2 : Sized (32);
   B  : Both (512);
   Q  : Square (128);

end Task_Size;
