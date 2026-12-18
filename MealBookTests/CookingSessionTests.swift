import Testing
@testable import MealBook

struct CookingSessionTests {
    private static func steps(_ count: Int) -> [CookingStep] {
        (0..<count).map { CookingStep(number: $0 + 1, text: "Step text \($0 + 1)") }
    }

    private let fiveSteps = CookingSession(steps: steps(5))

    @Test func newSessionStartsAtFirstStep() {
        #expect(fiveSteps.currentStepNumber == 1)
        #expect(fiveSteps.currentStep?.number == 1)
        #expect(fiveSteps.stepCount == 5)
    }

    @Test func backIsDisabledOnFirstStep() {
        var session = fiveSteps
        #expect(session.isFirstStep)
        #expect(!session.canGoBack)

        session.goBack()
        #expect(session.currentStepNumber == 1)
    }

    @Test func nextAdvancesExactlyOneStep() {
        var session = fiveSteps
        for expected in 2...5 {
            session.goNext()
            #expect(session.currentStepNumber == expected)
        }
    }

    @Test func lastStepShowsDoneAndNextCannotPassIt() {
        var session = fiveSteps
        for _ in 0..<4 { session.goNext() }
        #expect(session.isLastStep)
        #expect(!session.canGoNext)
        #expect(session.canGoBack)

        session.goNext()
        #expect(session.currentStepNumber == 5)
    }

    @Test func nextIsAvailableBeforeLastStep() {
        var session = fiveSteps
        for _ in 0..<3 {
            #expect(session.canGoNext)
            #expect(!session.isLastStep)
            session.goNext()
        }
    }

    @Test func backReturnsToPreviousStep() {
        var session = fiveSteps
        session.goNext()
        session.goNext()
        session.goBack()
        #expect(session.currentStepNumber == 2)
        session.goBack()
        #expect(session.isFirstStep)
    }

    @Test(arguments: [(1, 0.2), (2, 0.4), (3, 0.6), (4, 0.8), (5, 1.0)])
    func progressUsesCurrentStepAndStepCount(step: Int, expected: Double) {
        var session = fiveSteps
        for _ in 1..<step { session.goNext() }
        #expect(abs(session.progress - expected) < 0.0001)
    }

    @Test func progressAdaptsToActualStepCount() {
        var session = CookingSession(steps: Self.steps(3))
        #expect(abs(session.progress - 1.0 / 3.0) < 0.0001)
        session.goNext()
        session.goNext()
        #expect(session.progress == 1.0)
    }

    @Test func singleStepRecipeIsBothFirstAndLast() {
        let session = CookingSession(steps: Self.steps(1))
        #expect(session.isFirstStep)
        #expect(session.isLastStep)
        #expect(!session.canGoBack)
        #expect(session.progress == 1.0)
    }

    @Test func emptyRecipeIsSafe() {
        var session = CookingSession(steps: [])
        #expect(session.currentStep == nil)
        #expect(session.currentStepNumber == 0)
        #expect(session.progress == 0)
        #expect(session.isLastStep)
        session.goNext()
        session.goBack()
        #expect(session.currentStepNumber == 0)
    }

    @Test func stepsWithoutDurationCanBeCompleted() {
        // No step carries a duration field; the session must still walk to the end.
        let steps = ["Whisk the batter.", "Pour into the pan.", "Flip and serve."]
            .enumerated()
            .map { CookingStep(number: $0.offset + 1, text: $0.element) }
        var session = CookingSession(steps: steps)
        var visited = [session.currentStep?.text]
        while session.canGoNext {
            session.goNext()
            visited.append(session.currentStep?.text)
        }
        #expect(visited == steps.map(\.text))
        #expect(session.isLastStep)
    }
}
