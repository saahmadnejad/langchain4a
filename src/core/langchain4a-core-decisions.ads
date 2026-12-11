--  Decision model primitives for System One / probabilistic classifiers
--  (mirrors langchain_core.decisions: Noul, Choice, Score).

with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

package Langchain4a.Core.Decisions is

   use Ada.Strings.Unbounded;

   type Question_Kind is (Noul, Choice, Score);

   package String_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => String);

   type Decision_Question is record
      Name         : Unbounded_String;
      Kind         : Question_Kind := Noul;
      Instructions : Unbounded_String;
      Options      : String_Vectors.Vector;
   end record;

   package Question_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Decision_Question);

   function Make_Noul
     (Name         : String;
      Instructions : String) return Decision_Question;

   function Make_Choice
     (Name         : String;
      Options      : String_Vectors.Vector;
      Instructions : String := "") return Decision_Question;

   function Make_Score
     (Name         : String;
      Levels       : String_Vectors.Vector;
      Instructions : String := "") return Decision_Question;

   type Probability_Entry is record
      Label : Unbounded_String;
      Prob  : Float := 0.0;
   end record;

   package Probability_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Probability_Entry);

   type Decision_Answer is record
      Name            : Unbounded_String;
      Kind            : Question_Kind := Noul;
      Noul_Prob       : Float := 0.0;
      Selected_Choice : Unbounded_String;
      Score_Value     : Float := 0.0;
      Confidence      : Float := 0.0;
      Probabilities   : Probability_Vectors.Vector;
   end record;

   package Answer_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Decision_Answer);

   type Decision_Result is record
      Success       : Boolean := False;
      Error_Message : Unbounded_String;
      Model         : Unbounded_String;
      Input_Tokens  : Natural := 0;
      Output_Tokens : Natural := 0;
      Answers       : Answer_Vectors.Vector;
   end record;

   function Has_Answer
     (Result : Decision_Result;
      Name   : String) return Boolean;

   function Find_Answer
     (Result : Decision_Result;
      Name   : String) return Decision_Answer;
   --  Returns the matching Decision_Answer, or raises Constraint_Error
   --  if Name is not present in Result.Answers.

   --  Abstract base for System One decision models
   type Decision_Model is abstract tagged private;

   procedure Evaluate
     (M         : in out Decision_Model;
      State     : String;
      Questions : Question_Vectors.Vector) is abstract;

   function Get_Decision (M : Decision_Model) return Decision_Result is abstract;

private

   type Decision_Model is abstract tagged null record;

end Langchain4a.Core.Decisions;
