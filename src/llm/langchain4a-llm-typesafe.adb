--  Implementation of TypeSafe AI Jev (System One) classifier client.

with Ada.Exceptions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Langchain4a.Net.JSON;

package body Langchain4a.LLM.TypeSafe is

   use Ada.Strings.Unbounded;
   use Langchain4a.Core.Decisions;
   use Langchain4a.Net;
   use Langchain4a.Net.JSON;

   package Fixed renames Ada.Strings.Fixed;

   function Append_String_Array
     (Items : String_Vectors.Vector) return String
   is
      Buf   : Unbounded_String;
      First : Boolean := True;
   begin
      Append (Buf, "[");
      for Item of Items loop
         if not First then
            Append (Buf, ", ");
         end if;
         First := False;
         Append (Buf, '"' & Escape_Json_String (Item) & '"');
      end loop;
      Append (Buf, "]");
      return To_String (Buf);
   end Append_String_Array;

   ---------------
   -- Configure --
   ---------------

   procedure Configure
     (Client : in out TypeSafe_Classifier'Class;
      Cfg    : Langchain4a.Core.Config.TypeSafe_Config) is
   begin
      Client.API_Key      := Cfg.API_Key;
      Client.Endpoint     := Cfg.Endpoint;
      Client.Model        := Cfg.Model;
      Client.Proxy_Config := Cfg.Proxy;
   end Configure;

   ------------------
   -- Toggle_Proxy --
   ------------------

   procedure Toggle_Proxy
     (Client : in out TypeSafe_Classifier'Class;
      Enable : Boolean) is
   begin
      if Enable then
         Client.Proxy_Config.Mode := Socks5;
      else
         Client.Proxy_Config.Mode := Disabled;
      end if;
   end Toggle_Proxy;

   ------------------
   -- Get_Decision --
   ------------------

   overriding function Get_Decision
     (Client : TypeSafe_Classifier) return Decision_Result is
   begin
      return Client.Last_Decision;
   end Get_Decision;

   ------------------------
   -- Build_Request_Body --
   ------------------------

   function Build_Request_Body
     (State     : String;
      Model     : String;
      Questions : Question_Vectors.Vector) return String
   is
      Buf   : Unbounded_String;
      First : Boolean := True;
   begin
      Append (Buf, "{""model"": """ & Escape_Json_String (Model) & """, ");
      Append (Buf, """state"": """ & Escape_Json_String (State) & """, ");
      Append (Buf, """questions"": {");

      for Q of Questions loop
         if not First then
            Append (Buf, ", ");
         end if;
         First := False;

         Append (Buf, '"' & Escape_Json_String (To_String (Q.Name)) & """: {");
         case Q.Kind is
            when Noul =>
               Append (Buf, """type"": ""noul""");

            when Choice =>
               Append (Buf, """type"": ""choice"", ");
               Append (Buf, """options"": " & Append_String_Array (Q.Options));

            when Score =>
               Append (Buf, """type"": ""score"", ");
               Append (Buf, """levels"": " & Append_String_Array (Q.Options));
         end case;

         if Length (Q.Instructions) > 0 then
            Append
              (Buf,
               ", ""instructions"": """
               & Escape_Json_String (To_String (Q.Instructions))
               & '"');
         end if;
         Append (Buf, "}");
      end loop;

      Append (Buf, "}}");
      return To_String (Buf);
   end Build_Request_Body;

   function Parse_Probabilities
     (Q_Obj                : String;
      Options              : String_Vectors.Vector;
      Allow_Index_Fallback : Boolean) return Probability_Vectors.Vector
   is
      Probs_Obj : constant String :=
        Extract_Json_Object (Q_Obj, "probabilities");
      Result    : Probability_Vectors.Vector;
      Idx       : Natural := 0;
   begin
      if Probs_Obj = "" then
         return Result;
      end if;

      for Opt of Options loop
         declare
            Prob_Val : Float := Extract_Json_Float (Probs_Obj, Opt, -1.0);
         begin
            if Prob_Val < 0.0 and then Allow_Index_Fallback then
               declare
                  Idx_Key : constant String :=
                    Fixed.Trim (Natural'Image (Idx), Ada.Strings.Both);
               begin
                  Prob_Val := Extract_Json_Float (Probs_Obj, Idx_Key, 0.0);
               end;
            elsif Prob_Val < 0.0 then
               Prob_Val := 0.0;
            end if;

            Result.Append
              (Probability_Entry'
                 (Label => To_Unbounded_String (Opt),
                  Prob  => Prob_Val));
         end;
         Idx := Idx + 1;
      end loop;
      return Result;
   end Parse_Probabilities;

   --------------------
   -- Parse_Response --
   --------------------

   function Parse_Response
     (Response  : HTTP_Response;
      Questions : Question_Vectors.Vector) return Decision_Result
   is
      Result   : Decision_Result;
      Body_Str : constant String := To_String (Response.Content);
   begin
      if Response.Status_Code /= 200 then
         declare
            Err_Msg : constant String :=
              Extract_Json_String (Body_Str, "message");
         begin
            Result.Success := False;
            Result.Error_Message :=
              To_Unbounded_String
                ("Error: "
                 & (if Err_Msg /= ""
                    then Err_Msg
                    else "HTTP "
                      & Fixed.Trim
                          (Natural'Image (Response.Status_Code),
                           Ada.Strings.Both)));
            return Result;
         end;
      end if;

      Result.Success := True;
      Result.Model :=
        To_Unbounded_String (Extract_Json_String (Body_Str, "model"));

      declare
         Usage_Obj : constant String :=
           Extract_Json_Object (Body_Str, "usage");
         Usage_Src : constant String :=
           (if Usage_Obj /= "" then Usage_Obj else Body_Str);
      begin
         Result.Input_Tokens  := Extract_Json_Integer (Usage_Src, "input_tokens");
         Result.Output_Tokens := Extract_Json_Integer (Usage_Src, "output_tokens");
      end;

      declare
         Answers_Obj : constant String :=
           Extract_Json_Object (Body_Str, "answers");
      begin
         for Q of Questions loop
            declare
               Q_Name : constant String := To_String (Q.Name);
               Q_Obj  : constant String :=
                 Extract_Json_Object (Answers_Obj, Q_Name);
               Ans    : Decision_Answer;
            begin
               Ans.Name := Q.Name;
               Ans.Kind := Q.Kind;

               if Q_Obj /= "" then
                  case Q.Kind is
                     when Noul =>
                        Ans.Noul_Prob := Extract_Json_Float (Q_Obj, "noul");

                     when Choice =>
                        Ans.Selected_Choice :=
                          To_Unbounded_String
                            (Extract_Json_String (Q_Obj, "choice"));
                        Ans.Confidence :=
                          Extract_Json_Float (Q_Obj, "confidence");
                        Ans.Probabilities :=
                          Parse_Probabilities
                            (Q_Obj, Q.Options, Allow_Index_Fallback => False);

                     when Score =>
                        Ans.Score_Value :=
                          Extract_Json_Float (Q_Obj, "score");
                        Ans.Confidence :=
                          Extract_Json_Float (Q_Obj, "confidence");
                        Ans.Probabilities :=
                          Parse_Probabilities
                            (Q_Obj, Q.Options, Allow_Index_Fallback => True);
                  end case;
               end if;

               Result.Answers.Append (Ans);
            end;
         end loop;
      end;

      return Result;
   end Parse_Response;

   --------------
   -- Evaluate --
   --------------

   overriding procedure Evaluate
     (Client    : in out TypeSafe_Classifier;
      State     : String;
      Questions : Question_Vectors.Vector)
   is
      Req_Body : constant String :=
        Build_Request_Body
          (State     => State,
           Model     => To_String (Client.Model),
           Questions => Questions);
   begin
      declare
         Response : constant HTTP_Response :=
           Perform_Request
             (URL          => To_String (Client.Endpoint),
              Method       => "POST",
              Content_Type => "application/json",
              Data         => Req_Body,
              API_Key      => To_String (Client.API_Key),
              Proxy        => Client.Proxy_Config);
      begin
         Client.Last_Decision := Parse_Response (Response, Questions);
      end;
   exception
      when E : others =>
         Client.Last_Decision :=
           (Success       => False,
            Error_Message =>
              To_Unbounded_String
                ("Error: " & Ada.Exceptions.Exception_Message (E)),
            others        => <>);
         raise;
   end Evaluate;

end Langchain4a.LLM.TypeSafe;
