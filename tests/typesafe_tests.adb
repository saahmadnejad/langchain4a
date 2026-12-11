--  Implementation of TypeSafe_Tests.

with Ada.Streams;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with GNAT.Sockets;

with AUnit.Assertions;
with AUnit.Test_Caller;

with Langchain4a.Core.Config;
with Langchain4a.Core.Decisions;
with Langchain4a.LLM.TypeSafe;
with Langchain4a.Net;
with Langchain4a.Net.JSON;

package body TypeSafe_Tests is

   use Ada.Streams;
   use Ada.Strings.Unbounded;
   use AUnit.Assertions;
   use GNAT.Sockets;
   use Langchain4a.Core.Decisions;
   use Langchain4a.LLM.TypeSafe;
   use Langchain4a.Net;
   use Langchain4a.Net.JSON;

   package Fixed renames Ada.Strings.Fixed;
   package Caller is new AUnit.Test_Caller (Test_Fixture);

   function Sample_Questions return Question_Vectors.Vector is
      Qs     : Question_Vectors.Vector;
      Opts   : String_Vectors.Vector;
      Levels : String_Vectors.Vector;
   begin
      Opts.Append ("billing");
      Opts.Append ("technical");

      Levels.Append ("low");
      Levels.Append ("medium");
      Levels.Append ("high");

      Qs.Append (Make_Noul ("is_urgent", "Conveys urgency"));
      Qs.Append (Make_Choice ("category", Opts, "Primary category"));
      Qs.Append (Make_Score ("frustration", Levels, "Customer frustration"));
      return Qs;
   end Sample_Questions;

   Sample_Json_Body : constant String :=
     "{""model"": ""jev-latest"", "
     & """answers"": {"
     & """is_urgent"": {""type"": ""noul"", ""noul"": 0.97}, "
     & """category"": {""type"": ""choice"", ""choice"": ""billing"", "
     & """confidence"": 0.94, ""probabilities"": {""billing"": 0.96, ""technical"": 0.04}}, "
     & """frustration"": {""type"": ""score"", ""score"": 1.4, ""confidence"": 0.82, "
     & """probabilities"": {""0"": 0.1, ""1"": 0.5, ""2"": 0.4}}"
     & "}, "
     & """usage"": {""input_tokens"": 42, ""output_tokens"": 9}}";

   Fixed_Http_Response : constant String :=
     "HTTP/1.1 200 OK" & ASCII.CR & ASCII.LF
     & "Content-Type: application/json" & ASCII.CR & ASCII.LF
     & "Connection: close" & ASCII.CR & ASCII.LF
     & "Content-Length:" & Fixed.Trim (Natural'Image (Sample_Json_Body'Length), Ada.Strings.Both)
     & ASCII.CR & ASCII.LF
     & ASCII.CR & ASCII.LF
     & Sample_Json_Body;

   task type Responder is
      entry Start (Port : out Natural);
   end Responder;

   task body Responder is
      Addr   : Sock_Addr_Type :=
        (Family => Family_Inet,
         Addr   => Inet_Addr ("127.0.0.1"),
         Port   => 0);
      Server : Socket_Type;
      Client : Socket_Type;
      From   : Sock_Addr_Type;
      Buf    : Stream_Element_Array (1 .. 4096);
      Last   : Stream_Element_Offset;
      Sent   : Stream_Element_Offset;
      Sel    : Selector_Type;
      R_Set  : Socket_Set_Type;
      W_Set  : Socket_Set_Type;
      Status : Selector_Status;
      Sea    : constant Stream_Element_Array
        (1 .. Stream_Element_Offset (Fixed_Http_Response'Length)) :=
        (for I in 1 .. Stream_Element_Offset (Fixed_Http_Response'Length) =>
           Stream_Element (Character'Pos
             (Fixed_Http_Response (Positive (I)))));
   begin
      Create_Socket (Server, Family_Inet, Socket_Stream);
      Set_Socket_Option (Server, Socket_Level, (Reuse_Address, True));
      Bind_Socket (Server, Addr);
      Addr := Get_Socket_Name (Server);
      Listen_Socket (Server, 1);
      accept Start (Port : out Natural) do
         Port := Natural (Addr.Port);
      end Start;

      Create_Selector (Sel);
      Set (R_Set, Server);
      Check_Selector (Sel, R_Set, W_Set, Status, Timeout => 2.0);
      if Status = Completed then
         Accept_Socket (Server, Client, From);
         Set_Socket_Option (Client, Socket_Level, (Receive_Timeout, 2.0));
         Receive_Socket (Client, Buf, Last);
         Send_Socket (Client, Sea, Sent);
         Close_Socket (Client);
      end if;
      Empty (R_Set);
      Close_Selector (Sel);
      Close_Socket (Server);
   end Responder;

   -----------
   -- Tests --
   -----------

   procedure Given_Questions_When_BuildRequestBody_Then_ValidSystemOneJsonProduced
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      Qs       : Question_Vectors.Vector;
      Body_Str : Unbounded_String;
   begin
      --  Arrange
      Qs := Sample_Questions;

      --  Act
      Body_Str := To_Unbounded_String
        (Build_Request_Body
           (State     => "Line1" & ASCII.LF & """Urgent"" help",
            Model     => "jev-latest",
            Questions => Qs));

      --  Assert
      Assert (Extract_Json_String (To_String (Body_Str), "model") = "jev-latest",
              "Expected model jev-latest in request body");
      Assert (Fixed.Index (To_String (Body_Str), """state"": ""Line1\n\""Urgent\"" help""") > 0,
              "Expected escaped state in request body");
      Assert (Fixed.Index (To_String (Body_Str), """is_urgent"": {""type"": ""noul""") > 0,
              "Expected noul question in request body");
      Assert (Fixed.Index (To_String (Body_Str), """category"": {""type"": ""choice"", ""options"": [""billing"", ""technical""]") > 0,
              "Expected choice question in request body");
      Assert (Fixed.Index (To_String (Body_Str), """frustration"": {""type"": ""score"", ""levels"": [""low"", ""medium"", ""high""]") > 0,
              "Expected score question in request body");
   end Given_Questions_When_BuildRequestBody_Then_ValidSystemOneJsonProduced;

   procedure Given_Http200WithAllQuestionTypes_When_ParseResponse_Then_AnswersAndUsageParsed
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      Qs   : constant Question_Vectors.Vector := Sample_Questions;
      Resp : HTTP_Response;
      Res  : Decision_Result;
   begin
      --  Arrange
      Resp.Status_Code := 200;
      Resp.Content     := To_Unbounded_String (Sample_Json_Body);

      --  Act
      Res := Parse_Response (Resp, Qs);

      --  Assert
      Assert (Res.Success, "Expected Success = True");
      Assert (To_String (Res.Model) = "jev-latest", "Expected model jev-latest");
      Assert (Res.Input_Tokens = 42, "Expected 42 input_tokens");
      Assert (Res.Output_Tokens = 9, "Expected 9 output_tokens");
      Assert (Has_Answer (Res, "is_urgent"), "Missing is_urgent answer");
      Assert (Has_Answer (Res, "category"), "Missing category answer");
      Assert (Has_Answer (Res, "frustration"), "Missing frustration answer");

      declare
         A_Noul   : constant Decision_Answer := Find_Answer (Res, "is_urgent");
         A_Choice : constant Decision_Answer := Find_Answer (Res, "category");
         A_Score  : constant Decision_Answer := Find_Answer (Res, "frustration");
      begin
         Assert (abs (A_Noul.Noul_Prob - 0.97) < 0.001, "Expected noul 0.97");
         Assert (To_String (A_Choice.Selected_Choice) = "billing",
                 "Expected choice billing");
         Assert (abs (A_Choice.Confidence - 0.94) < 0.001,
                 "Expected choice confidence 0.94");
         Assert (Natural (A_Choice.Probabilities.Length) = 2,
                 "Expected 2 choice probabilities");
         Assert (abs (A_Choice.Probabilities.Element (1).Prob - 0.96) < 0.001,
                 "Expected billing prob 0.96");
         Assert (abs (A_Score.Score_Value - 1.4) < 0.001,
                 "Expected score 1.4");
         Assert (Natural (A_Score.Probabilities.Length) = 3,
                 "Expected 3 score probabilities");
         Assert (abs (A_Score.Probabilities.Element (2).Prob - 0.5) < 0.001,
                 "Expected medium score prob 0.5");
      end;
   end Given_Http200WithAllQuestionTypes_When_ParseResponse_Then_AnswersAndUsageParsed;

   procedure Given_HttpErrorResponse_When_ParseResponse_Then_FailureAndErrorMessageSet
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      Qs   : constant Question_Vectors.Vector := Sample_Questions;
      Resp : HTTP_Response;
      Res  : Decision_Result;
   begin
      --  Arrange
      Resp.Status_Code := 401;
      Resp.Content     := To_Unbounded_String ("{""error"": {""message"": ""Invalid API key""}}");

      --  Act
      Res := Parse_Response (Resp, Qs);

      --  Assert
      Assert (not Res.Success, "Expected Success = False");
      Assert (To_String (Res.Error_Message) = "Error: Invalid API key",
              "Unexpected error message: " & To_String (Res.Error_Message));
   end Given_HttpErrorResponse_When_ParseResponse_Then_FailureAndErrorMessageSet;

   procedure Given_Classifier_When_ConfigureAndToggleProxy_Then_NoException
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      Cfg    : Langchain4a.Core.Config.TypeSafe_Config;
      Client : TypeSafe_Classifier;
   begin
      --  Arrange
      Cfg.API_Key := To_Unbounded_String ("ts-key");
      Cfg.Model   := To_Unbounded_String ("jev-latest");

      --  Act
      Client.Configure (Cfg);
      Client.Toggle_Proxy (True);
      Client.Toggle_Proxy (False);

      --  Assert
      Assert (not Client.Get_Decision.Success,
              "Expected initial Get_Decision.Success = False");
   end Given_Classifier_When_ConfigureAndToggleProxy_Then_NoException;

   procedure Given_LocalHttpListener_When_Evaluate_Then_DecisionResultPopulated
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      R      : Responder;
      Port   : Natural;
      Cfg    : Langchain4a.Core.Config.TypeSafe_Config;
      Client : TypeSafe_Classifier;
      Qs     : constant Question_Vectors.Vector := Sample_Questions;
      Res    : Decision_Result;
   begin
      --  Arrange
      R.Start (Port);
      Cfg.API_Key  := To_Unbounded_String ("test-ts-key");
      Cfg.Endpoint := To_Unbounded_String
        ("http://127.0.0.1:"
         & Fixed.Trim (Port'Image, Ada.Strings.Both)
         & "/v1/systemone");
      Cfg.Model    := To_Unbounded_String ("jev-latest");
      Client.Configure (Cfg);

      --  Act
      Client.Evaluate ("Stripe has been failing for 3 days!", Qs);
      Res := Client.Get_Decision;

      --  Assert
      Assert (Res.Success, "Expected Evaluate to succeed against local listener");
      Assert (abs (Find_Answer (Res, "is_urgent").Noul_Prob - 0.97) < 0.001,
              "Expected noul prob 0.97 from listener");
      Assert (To_String (Find_Answer (Res, "category").Selected_Choice) = "billing",
              "Expected category billing from listener");
   end Given_LocalHttpListener_When_Evaluate_Then_DecisionResultPopulated;

   procedure Given_DecisionResult_When_FindAnswerMissing_Then_ConstraintErrorRaised
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      Res   : Decision_Result;
      Found : Boolean;
   begin
      --  Arrange
      Res := (others => <>);

      --  Act
      Found := Has_Answer (Res, "missing");

      --  Assert
      Assert (not Found, "Expected Has_Answer False");
      declare
         Ignored : Decision_Answer;
         pragma Unreferenced (Ignored);
      begin
         Ignored := Find_Answer (Res, "missing");
         Assert (False, "Expected Constraint_Error for missing answer");
      exception
         when Constraint_Error =>
            null;
      end;
   end Given_DecisionResult_When_FindAnswerMissing_Then_ConstraintErrorRaised;

   -----------
   -- Suite --
   -----------

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      S : constant AUnit.Test_Suites.Access_Test_Suite :=
            AUnit.Test_Suites.New_Suite;
   begin
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("TypeSafe Build_Request_Body",
                           Given_Questions_When_BuildRequestBody_Then_ValidSystemOneJsonProduced'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("TypeSafe Parse_Response 200 OK",
                           Given_Http200WithAllQuestionTypes_When_ParseResponse_Then_AnswersAndUsageParsed'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("TypeSafe Parse_Response HTTP error",
                           Given_HttpErrorResponse_When_ParseResponse_Then_FailureAndErrorMessageSet'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("TypeSafe Configure and Toggle_Proxy",
                           Given_Classifier_When_ConfigureAndToggleProxy_Then_NoException'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("TypeSafe Evaluate against local listener",
                           Given_LocalHttpListener_When_Evaluate_Then_DecisionResultPopulated'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("TypeSafe Find_Answer missing raises Constraint_Error",
                           Given_DecisionResult_When_FindAnswerMissing_Then_ConstraintErrorRaised'Access));
      return S;
   end Suite;

end TypeSafe_Tests;
