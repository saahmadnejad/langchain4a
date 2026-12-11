--  Implementation of Langchain4a.Core.Decisions constructors and lookups.

package body Langchain4a.Core.Decisions is

   ---------------
   -- Make_Noul --
   ---------------

   function Make_Noul
     (Name         : String;
      Instructions : String) return Decision_Question is
   begin
      return
        (Name         => To_Unbounded_String (Name),
         Kind         => Noul,
         Instructions => To_Unbounded_String (Instructions),
         Options      => String_Vectors.Empty_Vector);
   end Make_Noul;

   -----------------
   -- Make_Choice --
   -----------------

   function Make_Choice
     (Name         : String;
      Options      : String_Vectors.Vector;
      Instructions : String := "") return Decision_Question is
   begin
      return
        (Name         => To_Unbounded_String (Name),
         Kind         => Choice,
         Instructions => To_Unbounded_String (Instructions),
         Options      => Options);
   end Make_Choice;

   ----------------
   -- Make_Score --
   ----------------

   function Make_Score
     (Name         : String;
      Levels       : String_Vectors.Vector;
      Instructions : String := "") return Decision_Question is
   begin
      return
        (Name         => To_Unbounded_String (Name),
         Kind         => Score,
         Instructions => To_Unbounded_String (Instructions),
         Options      => Levels);
   end Make_Score;

   ----------------
   -- Has_Answer --
   ----------------

   function Has_Answer
     (Result : Decision_Result;
      Name   : String) return Boolean is
   begin
      for A of Result.Answers loop
         if To_String (A.Name) = Name then
            return True;
         end if;
      end loop;
      return False;
   end Has_Answer;

   -----------------
   -- Find_Answer --
   -----------------

   function Find_Answer
     (Result : Decision_Result;
      Name   : String) return Decision_Answer is
   begin
      for A of Result.Answers loop
         if To_String (A.Name) = Name then
            return A;
         end if;
      end loop;
      raise Constraint_Error with "Answer not found: " & Name;
   end Find_Answer;

end Langchain4a.Core.Decisions;
