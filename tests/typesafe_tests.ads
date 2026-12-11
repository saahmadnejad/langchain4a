--  Unit and local-listener tests for Langchain4a.LLM.TypeSafe (Jev).

with AUnit.Test_Fixtures;
with AUnit.Test_Suites;

package TypeSafe_Tests is

   type Test_Fixture is new AUnit.Test_Fixtures.Test_Fixture with record
      null;
   end record;

   procedure Given_Questions_When_BuildRequestBody_Then_ValidSystemOneJsonProduced
     (T : in out Test_Fixture);

   procedure Given_Http200WithAllQuestionTypes_When_ParseResponse_Then_AnswersAndUsageParsed
     (T : in out Test_Fixture);

   procedure Given_HttpErrorResponse_When_ParseResponse_Then_FailureAndErrorMessageSet
     (T : in out Test_Fixture);

   procedure Given_Classifier_When_ConfigureAndToggleProxy_Then_NoException
     (T : in out Test_Fixture);

   procedure Given_LocalHttpListener_When_Evaluate_Then_DecisionResultPopulated
     (T : in out Test_Fixture);

   procedure Given_DecisionResult_When_FindAnswerMissing_Then_ConstraintErrorRaised
     (T : in out Test_Fixture);

   function Suite return AUnit.Test_Suites.Access_Test_Suite;

end TypeSafe_Tests;
