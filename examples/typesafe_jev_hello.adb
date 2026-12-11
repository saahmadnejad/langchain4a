--  Example: Evaluate a support ticket with TypeSafe AI's Jev ("System One")
--
--  Build (from project root):
--    alr exec -- gnatmake -P examples/typesafe_jev_hello.gpr
--  Run (sources .env if present):
--    ./run.sh ./examples/examples/typesafe_jev_hello
--
--  Requires: TYPESAFE_API_KEY environment variable set.

with Ada.Strings.Unbounded;
with Ada.Text_IO;

with Langchain4a;
with Langchain4a.Core.Config;
with Langchain4a.Core.Decisions;
with Langchain4a.LLM.TypeSafe;

procedure Typesafe_Jev_Hello is
   use Ada.Strings.Unbounded;
   use Ada.Text_IO;
   use Langchain4a.Core.Decisions;

   Config     : Langchain4a.Core.Config.Configuration;
   Classifier : Langchain4a.LLM.TypeSafe.TypeSafe_Classifier;
   Questions  : Question_Vectors.Vector;
   Categories : String_Vectors.Vector;
   Severity   : String_Vectors.Vector;
   Result     : Decision_Result;
begin
   Langchain4a.Initialize;
   Langchain4a.Core.Config.Load_From_Env (Config);

   if Length (Config.TypeSafe_Cfg.API_Key) = 0 then
      Put_Line ("Error: TYPESAFE_API_KEY environment variable not set.");
      Langchain4a.Finalize;
      return;
   end if;

   Classifier.Configure (Config.TypeSafe_Cfg);

   Categories.Append ("billing");
   Categories.Append ("technical");
   Categories.Append ("account");
   Categories.Append ("other");

   Severity.Append ("low");
   Severity.Append ("medium");
   Severity.Append ("critical");

   Questions.Append
     (Make_Noul
        ("is_urgent",
         "The message conveys urgency or time-sensitivity"));
   Questions.Append
     (Make_Choice
        ("category",
         Categories,
         "Identify the primary category of the support request"));
   Questions.Append
     (Make_Score
        ("severity",
         Severity,
         "Rate the operational severity of the issue"));

   Classifier.Evaluate
     (State     =>
        "Our checkout API has returned 500s for 20 minutes and customers cannot pay!",
      Questions => Questions);

   Result := Classifier.Get_Decision;
   if Result.Success then
      Put_Line ("Model: " & To_String (Result.Model));
      Put_Line
        ("is_urgent (noul): "
         & Float'Image (Find_Answer (Result, "is_urgent").Noul_Prob));
      Put_Line
        ("category (choice): "
         & To_String (Find_Answer (Result, "category").Selected_Choice));
      Put_Line
        ("severity (score): "
         & Float'Image (Find_Answer (Result, "severity").Score_Value));
      Put_Line
        ("Tokens: in="
         & Natural'Image (Result.Input_Tokens)
         & ", out="
         & Natural'Image (Result.Output_Tokens));
   else
      Put_Line (To_String (Result.Error_Message));
   end if;

   Langchain4a.Finalize;
end Typesafe_Jev_Hello;
