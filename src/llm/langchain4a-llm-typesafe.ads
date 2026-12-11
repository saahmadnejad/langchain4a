--  TypeSafe AI Jev ("System One" decision model) client.
--  Targets POST https://api.typesafe.ai/v1/systemone.

with Ada.Strings.Unbounded;
with Langchain4a.Core.Config;
with Langchain4a.Core.Decisions;
with Langchain4a.Net;

package Langchain4a.LLM.TypeSafe is

   type TypeSafe_Classifier is
     new Langchain4a.Core.Decisions.Decision_Model with private;

   procedure Configure
     (Client : in out TypeSafe_Classifier'Class;
      Cfg    : Langchain4a.Core.Config.TypeSafe_Config);

   procedure Toggle_Proxy
     (Client : in out TypeSafe_Classifier'Class;
      Enable : Boolean);

   overriding procedure Evaluate
     (Client    : in out TypeSafe_Classifier;
      State     : String;
      Questions : Langchain4a.Core.Decisions.Question_Vectors.Vector);

   overriding function Get_Decision
     (Client : TypeSafe_Classifier)
      return Langchain4a.Core.Decisions.Decision_Result;

   function Build_Request_Body
     (State     : String;
      Model     : String;
      Questions : Langchain4a.Core.Decisions.Question_Vectors.Vector)
      return String;

   function Parse_Response
     (Response  : Langchain4a.Net.HTTP_Response;
      Questions : Langchain4a.Core.Decisions.Question_Vectors.Vector)
      return Langchain4a.Core.Decisions.Decision_Result;

private

   type TypeSafe_Classifier is
     new Langchain4a.Core.Decisions.Decision_Model with record
      API_Key       : Ada.Strings.Unbounded.Unbounded_String;
      Endpoint      : Ada.Strings.Unbounded.Unbounded_String;
      Model         : Ada.Strings.Unbounded.Unbounded_String;
      Proxy_Config  : Langchain4a.Net.Proxy_Settings;
      Last_Decision : Langchain4a.Core.Decisions.Decision_Result;
   end record;

end Langchain4a.LLM.TypeSafe;
