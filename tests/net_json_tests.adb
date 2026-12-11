--  Frontend + backend unit tests for Langchain4a.Net.JSON extraction.

with Ada.Strings.Unbounded;

with AUnit.Assertions;
with AUnit.Test_Caller;
with AUnit.Test_Fixtures;

with Langchain4a.Net.JSON;

package body Net_Json_Tests is

   use Ada.Strings.Unbounded;
   use AUnit.Assertions;
   use Langchain4a.Net.JSON;

   package Caller is new AUnit.Test_Caller (Test_Fixture);

   overriding procedure Set_Up (T : in out Test_Fixture) is
      pragma Unreferenced (T);
   begin
      null;
   end Set_Up;

   overriding procedure Tear_Down (T : in out Test_Fixture) is
      pragma Unreferenced (T);
   begin
      null;
   end Tear_Down;

   --------------------------------------------------------------------------
   --  Extract_Json_String tests
   --------------------------------------------------------------------------

   procedure Given_JsonObjectWithString_When_KeyProvided_Then_StringValueReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant String :=
           Extract_Json_String ("{""key"": ""value""}", "key");
      begin
         --  Assert
         Assert (Result = "value",
                 "Expected 'value' for simple string key");
      end;
   end Given_JsonObjectWithString_When_KeyProvided_Then_StringValueReturned;

   procedure Given_JsonObjectWithoutKey_When_KeyProvided_Then_EmptyStringReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant String :=
           Extract_Json_String ("{""foo"": ""bar""}", "key");
      begin
         --  Assert
         Assert (Result = "",
                 "Missing key should return empty string");
      end;
   end Given_JsonObjectWithoutKey_When_KeyProvided_Then_EmptyStringReturned;

   procedure Given_JsonObjectWithEscapedQuote_When_KeyProvided_Then_QuoteUnescaped
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""key"": ""hello \""world\"""" }";
      begin
         --  Act
         declare
            Result : constant String := Extract_Json_String (JSON, "key");
         begin
            --  Assert
            Assert (Result = "hello ""world""",
                    "Escaped quotes should be unescaped, got: " & Result);
         end;
      end;
   end Given_JsonObjectWithEscapedQuote_When_KeyProvided_Then_QuoteUnescaped;

   procedure Given_JsonObjectWithEscapedNewline_When_KeyProvided_Then_LFReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""key"": ""hello\nworld""}";
      begin
         --  Act
         declare
            Result : constant String := Extract_Json_String (JSON, "key");
         begin
            --  Assert
            Assert (Result = "hello" & ASCII.LF & "world",
                    "Escaped newline should produce LF");
         end;
      end;
   end Given_JsonObjectWithEscapedNewline_When_KeyProvided_Then_LFReturned;

   procedure Given_JsonObjectWithEscapedTab_When_KeyProvided_Then_HTReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""key"": ""col1\tcol2""}";
      begin
         --  Act
         declare
            Result : constant String := Extract_Json_String (JSON, "key");
         begin
            --  Assert
            Assert (Result = "col1" & ASCII.HT & "col2",
                    "Escaped tab should produce HT");
         end;
      end;
   end Given_JsonObjectWithEscapedTab_When_KeyProvided_Then_HTReturned;

   procedure Given_JsonObjectWithMultipleKeys_When_AnyKeyProvided_Then_CorrectValueReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""a"": ""1"", ""b"": ""2"", ""c"": ""3""}";
      begin
         --  Act
         declare
            Val_A : constant String := Extract_Json_String (JSON, "a");
            Val_B : constant String := Extract_Json_String (JSON, "b");
            Val_C : constant String := Extract_Json_String (JSON, "c");
         begin
            --  Assert
            Assert (Val_A = "1", "Extract key a");
            Assert (Val_B = "2", "Extract key b");
            Assert (Val_C = "3", "Extract key c");
         end;
      end;
   end Given_JsonObjectWithMultipleKeys_When_AnyKeyProvided_Then_CorrectValueReturned;

   procedure Given_JsonObjectWithWhitespace_When_KeyProvided_Then_ValueExtracted
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String := "{ ""key"": ""value"" }";
      begin
         --  Act
         declare
            Result : constant String := Extract_Json_String (JSON, "key");
         begin
            --  Assert
            Assert (Result = "value",
                    "Should extract value with whitespace around braces");
         end;
      end;
   end Given_JsonObjectWithWhitespace_When_KeyProvided_Then_ValueExtracted;

   procedure Given_JsonObjectWithSimilarKeyNames_When_ShortKeyProvided_Then_CorrectValueReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""content"": ""hello"", ""my_content"": ""world""}";
      begin
         --  Act
         declare
            Val_Short : constant String := Extract_Json_String (JSON, "content");
            Val_Long  : constant String := Extract_Json_String (JSON, "my_content");
         begin
            --  Assert
            Assert (Val_Short = "hello",
                    "Should find 'content', not 'my_content'");
            Assert (Val_Long = "world",
                    "Should find 'my_content'");
         end;
      end;
   end Given_JsonObjectWithSimilarKeyNames_When_ShortKeyProvided_Then_CorrectValueReturned;

   procedure Given_JsonObjectWithEmptyStringValue_When_KeyProvided_Then_EmptyStringReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant String :=
           Extract_Json_String ("{""key"": """"}", "key");
      begin
         --  Assert
         Assert (Result = "",
                 "Empty string value should return empty");
      end;
   end Given_JsonObjectWithEmptyStringValue_When_KeyProvided_Then_EmptyStringReturned;

   procedure Given_JsonObjectWithNestedObject_When_KeyAfterNested_Then_ValueReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""outer"": {""inner"": ""value""}, ""key"": ""found""}";
      begin
         --  Act
         declare
            Result : constant String := Extract_Json_String (JSON, "key");
         begin
            --  Assert
            Assert (Result = "found",
                    "Should extract value after nested object");
         end;
      end;
   end Given_JsonObjectWithNestedObject_When_KeyAfterNested_Then_ValueReturned;

   procedure Given_JsonObjectWithArrayValue_When_KeyProvided_Then_EmptyStringReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      declare
         JSON : constant String :=
           "{""key"": [1, 2, 3]}";
      begin
         --  Act
         declare
            Result : constant String := Extract_Json_String (JSON, "key");
         begin
            --  Assert
            Assert (Result = "",
                    "Array value should return empty (not a JSON string)");
         end;
      end;
   end Given_JsonObjectWithArrayValue_When_KeyProvided_Then_EmptyStringReturned;

   --------------------------------------------------------------------------
   --  Extract_Json_Integer tests
   --------------------------------------------------------------------------

   procedure Given_JsonObjectWithInteger_When_KeyProvided_Then_IntegerValueReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant Natural :=
           Extract_Json_Integer ("{""key"": 42}", "key");
      begin
         --  Assert
         Assert (Result = 42, "Expected 42 for integer value");
      end;
   end Given_JsonObjectWithInteger_When_KeyProvided_Then_IntegerValueReturned;

   procedure Given_JsonObjectWithoutIntegerKey_When_KeyProvided_Then_ZeroReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant Natural :=
           Extract_Json_Integer ("{""foo"": 42}", "key");
      begin
         --  Assert
         Assert (Result = 0, "Missing integer key should return 0");
      end;
   end Given_JsonObjectWithoutIntegerKey_When_KeyProvided_Then_ZeroReturned;

   procedure Given_JsonObjectWithZero_When_KeyProvided_Then_ZeroReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant Natural :=
           Extract_Json_Integer ("{""key"": 0}", "key");
      begin
         --  Assert
         Assert (Result = 0, "Expected 0 for zero integer value");
      end;
   end Given_JsonObjectWithZero_When_KeyProvided_Then_ZeroReturned;

   procedure Given_JsonObjectWithLargeInteger_When_KeyProvided_Then_LargeIntegerReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
   begin
      --  Arrange
      --  Act
      declare
         Result : constant Natural :=
           Extract_Json_Integer ("{""key"": 999999}", "key");
      begin
         --  Assert
         Assert (Result = 999999, "Expected 999999 for large integer value");
      end;
   end Given_JsonObjectWithLargeInteger_When_KeyProvided_Then_LargeIntegerReturned;

   procedure Given_JsonObjectWithFloat_When_KeyProvided_Then_FloatValueReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      --  Arrange
      JSON : constant String := "{""noul"": 0.99, ""score"": 1.4}";
      V1   : Float;
      V2   : Float;
   begin
      --  Act
      V1 := Extract_Json_Float (JSON, "noul");
      V2 := Extract_Json_Float (JSON, "score");

      --  Assert
      Assert (abs (V1 - 0.99) < 0.001, "Expected 0.99 for noul");
      Assert (abs (V2 - 1.4) < 0.001, "Expected 1.4 for score");
   end Given_JsonObjectWithFloat_When_KeyProvided_Then_FloatValueReturned;

   procedure Given_JsonObjectWithoutFloatKey_When_KeyProvided_Then_DefaultReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      --  Arrange
      JSON : constant String := "{""noul"": 0.5, ""bad"": .}";
      V1   : Float;
      V2   : Float;
   begin
      --  Act
      V1 := Extract_Json_Float (JSON, "missing", -1.0);
      V2 := Extract_Json_Float (JSON, "bad", -1.0);

      --  Assert
      Assert (abs (V1 - (-1.0)) < 0.001,
              "Expected default -1.0 for missing float key");
      Assert (abs (V2 - (-1.0)) < 0.001,
              "Expected default -1.0 for bare dot token");
   end Given_JsonObjectWithoutFloatKey_When_KeyProvided_Then_DefaultReturned;

   procedure Given_JsonObjectWithNestedObject_When_KeyProvided_Then_ObjectReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      --  Arrange
      JSON    : constant String :=
        "{""answers"": {""q1"": {""text"": ""{braces}"", ""noul"": 0.8}}}";
      Answers : Unbounded_String;
      Q1      : Unbounded_String;
   begin
      --  Act
      Answers := To_Unbounded_String (Extract_Json_Object (JSON, "answers"));
      Q1      := To_Unbounded_String
        (Extract_Json_Object (To_String (Answers), "q1"));

      --  Assert
      Assert (Length (Answers) > 0, "Expected non-empty answers object");
      Assert (Extract_Json_String (To_String (Q1), "text") = "{braces}",
              "Expected string with braces preserved inside nested object");
      Assert (abs (Extract_Json_Float (To_String (Q1), "noul") - 0.8) < 0.001,
              "Expected 0.8 inside nested object");
   end Given_JsonObjectWithNestedObject_When_KeyProvided_Then_ObjectReturned;

   procedure Given_StringWithSpecialChars_When_EscapeCalled_Then_EscapedJsonReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      --  Arrange
      Raw     : constant String :=
        "line1" & ASCII.LF & "tab" & ASCII.HT & """q""\b";
      Escaped : Unbounded_String;
   begin
      --  Act
      Escaped := To_Unbounded_String (Escape_Json_String (Raw));

      --  Assert
      Assert (To_String (Escaped) = "line1\ntab\t\""q\""\\b",
              "Unexpected escaped JSON string: " & To_String (Escaped));
   end Given_StringWithSpecialChars_When_EscapeCalled_Then_EscapedJsonReturned;

   procedure Given_JsonObjectWithIntegerFloat_When_ExtractFloatCalled_Then_FloatReturned
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      --  Arrange
      JSON : constant String :=
        "{""one"": 1, ""neg"": -2, ""dot"": .5, ""exp"": 1.e2}";
      V1   : Float;
      V2   : Float;
      V3   : Float;
      V4   : Float;
   begin
      --  Act
      V1 := Extract_Json_Float (JSON, "one");
      V2 := Extract_Json_Float (JSON, "neg");
      V3 := Extract_Json_Float (JSON, "dot");
      V4 := Extract_Json_Float (JSON, "exp");

      --  Assert
      Assert (abs (V1 - 1.0) < 0.001,
              "Expected 1.0 for integer-formatted float");
      Assert (abs (V2 - (-2.0)) < 0.001,
              "Expected -2.0 for negative integer-formatted float");
      Assert (abs (V3 - 0.5) < 0.001,
              "Expected 0.5 for leading-dot float");
      Assert (abs (V4 - 100.0) < 0.001,
              "Expected 100.0 for 1.e2 float");
   end Given_JsonObjectWithIntegerFloat_When_ExtractFloatCalled_Then_FloatReturned;

   procedure Given_StringWithControlChars_When_EscapeCalled_Then_UnicodeEscaped
     (T : in out Test_Fixture)
   is
      pragma Unreferenced (T);
      --  Arrange
      Raw     : constant String := "a" & Character'Val (1) & "b";
      Escaped : Unbounded_String;
   begin
      --  Act
      Escaped := To_Unbounded_String (Escape_Json_String (Raw));

      --  Assert
      Assert (To_String (Escaped) = "a\u0001b",
              "Expected \u0001 control escape, got: " & To_String (Escaped));
   end Given_StringWithControlChars_When_EscapeCalled_Then_UnicodeEscaped;

   --------------------------------------------------------------------------
   --  Suite
   --------------------------------------------------------------------------

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      S : constant AUnit.Test_Suites.Access_Test_Suite :=
            AUnit.Test_Suites.New_Suite;
   begin
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract simple JSON string",
                           Given_JsonObjectWithString_When_KeyProvided_Then_StringValueReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract missing key returns empty",
                           Given_JsonObjectWithoutKey_When_KeyProvided_Then_EmptyStringReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract escaped quote in JSON",
                           Given_JsonObjectWithEscapedQuote_When_KeyProvided_Then_QuoteUnescaped'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract escaped newline in JSON",
                           Given_JsonObjectWithEscapedNewline_When_KeyProvided_Then_LFReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract escaped tab in JSON",
                           Given_JsonObjectWithEscapedTab_When_KeyProvided_Then_HTReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract multiple keys from JSON",
                           Given_JsonObjectWithMultipleKeys_When_AnyKeyProvided_Then_CorrectValueReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract with whitespace tolerance",
                           Given_JsonObjectWithWhitespace_When_KeyProvided_Then_ValueExtracted'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract similar key names",
                           Given_JsonObjectWithSimilarKeyNames_When_ShortKeyProvided_Then_CorrectValueReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract empty string value",
                           Given_JsonObjectWithEmptyStringValue_When_KeyProvided_Then_EmptyStringReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract value after nested object",
                           Given_JsonObjectWithNestedObject_When_KeyAfterNested_Then_ValueReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract array value returns empty",
                           Given_JsonObjectWithArrayValue_When_KeyProvided_Then_EmptyStringReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract simple integer",
                           Given_JsonObjectWithInteger_When_KeyProvided_Then_IntegerValueReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract integer missing key returns 0",
                           Given_JsonObjectWithoutIntegerKey_When_KeyProvided_Then_ZeroReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract zero integer value",
                           Given_JsonObjectWithZero_When_KeyProvided_Then_ZeroReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract large integer value",
                           Given_JsonObjectWithLargeInteger_When_KeyProvided_Then_LargeIntegerReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract float value",
                           Given_JsonObjectWithFloat_When_KeyProvided_Then_FloatValueReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract missing float key returns default",
                           Given_JsonObjectWithoutFloatKey_When_KeyProvided_Then_DefaultReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract nested JSON object",
                           Given_JsonObjectWithNestedObject_When_KeyProvided_Then_ObjectReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Escape JSON string special chars",
                           Given_StringWithSpecialChars_When_EscapeCalled_Then_EscapedJsonReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Extract integer-formatted float value",
                           Given_JsonObjectWithIntegerFloat_When_ExtractFloatCalled_Then_FloatReturned'Access));
      AUnit.Test_Suites.Add_Test
        (S, Caller.Create ("Escape JSON control characters",
                           Given_StringWithControlChars_When_EscapeCalled_Then_UnicodeEscaped'Access));
      return S;
   end Suite;

end Net_Json_Tests;
