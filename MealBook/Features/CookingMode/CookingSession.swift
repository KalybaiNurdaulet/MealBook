import Foundation

/// State of one cooking-mode run through a recipe's steps.
///
/// Pure value type: navigation boundaries and progress live here, not in the
/// view controller, so they can be unit-tested. A new session always starts at step 1.
struct CookingSession: Equatable {
    let steps: [CookingStep]
    private(set) var currentIndex = 0

    init(steps: [CookingStep]) {
        self.steps = steps
    }

    var stepCount: Int { steps.count }

    var currentStep: CookingStep? {
        steps.indices.contains(currentIndex) ? steps[currentIndex] : nil
    }

    /// 1-based number of the current step, 0 when the recipe has no steps.
    var currentStepNumber: Int { steps.isEmpty ? 0 : currentIndex + 1 }

    var isFirstStep: Bool { currentIndex == 0 }

    /// True on the final step (and for a recipe without steps), where Done replaces Next.
    var isLastStep: Bool { currentIndex >= steps.count - 1 }

    var canGoBack: Bool { !isFirstStep }
    var canGoNext: Bool { !isLastStep }

    /// Share of steps reached, including the current one: step 1 of 5 → 0.2, step 5 of 5 → 1.0.
    var progress: Double {
        guard !steps.isEmpty else { return 0 }
        return Double(currentStepNumber) / Double(stepCount)
    }

    /// Moves to the next step. Never skips steps and never passes the last one.
    mutating func goNext() {
        guard canGoNext else { return }
        currentIndex += 1
    }

    /// Moves to the previous step. Does nothing on the first step.
    mutating func goBack() {
        guard canGoBack else { return }
        currentIndex -= 1
    }
}
