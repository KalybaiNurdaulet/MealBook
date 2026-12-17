import UIKit

/// Receives the result when the user finishes cooking with Done.
protocol CookingViewControllerDelegate: AnyObject {
    /// - Parameter rating: 1...5 chosen on the last step, or `nil` if the user didn't rate.
    func cookingViewController(_ controller: CookingViewController, didFinishWithRating rating: Int?)
}

/// Full-screen cooking mode. One screen is reused for every step:
/// Back / Next update the same labels from `CookingSession`.
/// Steps that mention a time ("bake for 25 minutes") get a countdown timer;
/// timers keep running while the user moves between steps.
final class CookingViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var headerLabel: UILabel!
    @IBOutlet private weak var recipeNameLabel: UILabel!
    @IBOutlet private weak var stepCountLabel: UILabel!
    @IBOutlet private weak var progressView: UIProgressView!
    @IBOutlet private weak var stepCardView: UIView!
    @IBOutlet private weak var stepNumberLabel: ChipLabel!
    @IBOutlet private weak var stepTextLabel: UILabel!
    @IBOutlet private weak var backButton: UIButton!
    @IBOutlet private weak var nextButton: UIButton!
    @IBOutlet private weak var ratingSection: UIStackView!
    @IBOutlet private weak var ratingTitleLabel: UILabel!
    @IBOutlet private weak var ratingHintLabel: UILabel!
    @IBOutlet private var ratingStarButtons: [UIButton]!
    @IBOutlet private weak var timerView: UIView!
    @IBOutlet private weak var timerTitleLabel: UILabel!
    @IBOutlet private weak var timerTimeLabel: UILabel!
    @IBOutlet private weak var timerStartButton: UIButton!
    @IBOutlet private weak var timerResetButton: UIButton!

    // MARK: - State

    weak var delegate: CookingViewControllerDelegate?

    private var mealName = ""
    private var session = CookingSession(steps: [])
    /// Rating chosen on the last step; 0 means "not rated".
    private var rating = 0 {
        // configure(...) runs before the view loads, when the outlets are still nil.
        didSet { if isViewLoaded { ratingStarButtons.renderStarRating(rating) } }
    }

    /// Timers by step number, only for steps whose text mentions a time.
    private var timers: [Int: CountdownTimer] = [:]
    /// Ticks once a second while at least one timer is running.
    private var ticker: Timer?

    /// Called by the presenting screen before the modal is shown.
    /// - Parameter currentRating: the user's existing rating, pre-selected on the last step.
    func configure(mealName: String, steps: [CookingStep], currentRating: Int?) {
        self.mealName = mealName
        session = CookingSession(steps: steps)
        rating = currentRating ?? 0
        timers = [:]
        for step in steps {
            if let seconds = CookingDuration.timerSeconds(in: step.text) {
                timers[step.number] = CountdownTimer(duration: seconds)
            }
        }
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        render(animated: false)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // The ticker retains its target, so it must be stopped when the screen goes away.
        stopTicker()
    }

    // MARK: - Actions

    /// Close leaves cooking mode without marking the dish as cooked.
    @IBAction private func closeTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func backTapped(_ sender: UIButton) {
        session.goBack()
        render(animated: true)
    }

    @IBAction private func ratingStarTapped(_ sender: UIButton) {
        rating = sender.tag
    }

    @IBAction private func timerStartTapped(_ sender: UIButton) {
        guard let number = session.currentStep?.number, var timer = timers[number] else { return }
        if timer.isRunning {
            timer.pause(at: Date())
        } else {
            timer.start(at: Date())
        }
        timers[number] = timer
        updateTicker()
        renderTimer()
    }

    @IBAction private func timerResetTapped(_ sender: UIButton) {
        guard let number = session.currentStep?.number else { return }
        timers[number]?.reset()
        updateTicker()
        renderTimer()
    }

    /// Next moves forward; on the last step it is Done, which reports the dish as cooked.
    @IBAction private func nextTapped(_ sender: UIButton) {
        if session.isLastStep {
            delegate?.cookingViewController(self, didFinishWithRating: Review.normalizedRating(rating))
            dismiss(animated: true)
        } else {
            session.goNext()
            render(animated: true)
        }
    }

    // MARK: - Rendering

    private func setUpViews() {
        closeButton.applyStyle(.text)
        closeButton.accessibilityIdentifier = "cooking.close"
        closeButton.accessibilityHint = String(localized: "Returns to the recipe")
        headerLabel.applyFont(.headline, weight: .semibold)
        headerLabel.accessibilityTraits = .header
        recipeNameLabel.applyFont(.title1, weight: .bold)
        recipeNameLabel.text = mealName
        stepCountLabel.applyFont(.footnote, weight: .semibold)
        stepCountLabel.accessibilityIdentifier = "cooking.stepLabel"
        stepCardView.applyCardStyle()
        stepNumberLabel.applyFont(.headline, weight: .semibold)
        stepNumberLabel.applyStyle(.accentFilled)
        stepNumberLabel.insets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        stepNumberLabel.isAccessibilityElement = false
        stepTextLabel.applyFont(.title3)
        stepTextLabel.accessibilityIdentifier = "cooking.stepText"
        backButton.applyStyle(.secondary)
        backButton.accessibilityIdentifier = "cooking.back"
        ratingTitleLabel.applyFont(.headline, weight: .semibold)
        ratingHintLabel.applyFont(.footnote)
        ratingStarButtons.configureAsStarRating(identifierPrefix: "cooking.star")
        ratingStarButtons.renderStarRating(rating)
        timerView.applyCardStyle()
        timerTitleLabel.applyFont(.footnote, weight: .semibold)
        timerTimeLabel.font = Typography.monospacedDigits(.title1)
        timerTimeLabel.adjustsFontForContentSizeCategory = true
        timerTimeLabel.accessibilityIdentifier = "cooking.timerTime"
        timerStartButton.accessibilityIdentifier = "cooking.timerStart"
        timerResetButton.applyStyle(.secondary, title: String(localized: "Reset"))
        timerResetButton.accessibilityIdentifier = "cooking.timerReset"
    }

    private func render(animated: Bool) {
        stepCountLabel.text = String(localized: "Step \(session.currentStepNumber) of \(session.stepCount)")
        progressView.setProgress(Float(session.progress), animated: animated)
        progressView.accessibilityValue = stepCountLabel.text

        if let step = session.currentStep {
            stepNumberLabel.isHidden = false
            stepNumberLabel.text = "\(step.number)"
            stepTextLabel.text = step.text
        } else {
            stepNumberLabel.isHidden = true
            stepTextLabel.text = String(localized: "This recipe has no steps yet.")
        }

        renderTimer()
        backButton.isEnabled = session.canGoBack
        // Rating is offered only before finishing, on the last step.
        ratingSection.isHidden = !session.isLastStep
        if session.isLastStep {
            nextButton.applyStyle(.primary, title: String(localized: "Done"), systemImage: "checkmark")
            nextButton.accessibilityIdentifier = "cooking.done"
            nextButton.accessibilityHint = String(localized: "Marks the dish as cooked and returns to the recipe")
        } else {
            nextButton.applyStyle(.primary, title: String(localized: "Next"))
            nextButton.accessibilityIdentifier = "cooking.next"
            nextButton.accessibilityHint = nil
        }

        if animated {
            // Tell VoiceOver the content changed and move focus to the new step.
            UIAccessibility.post(notification: .layoutChanged, argument: stepTextLabel)
        }
    }

    // MARK: - Timer

    private func renderTimer() {
        guard let number = session.currentStep?.number, let timer = timers[number] else {
            timerView.isHidden = true
            return
        }
        timerView.isHidden = false
        timerTimeLabel.text = CountdownTimer.format(timer.remaining(at: Date()))

        let minutes = Int(timer.duration / 60)
        let startTitle: String
        switch timer.state {
        case .idle:
            timerTitleLabel.text = String(localized: "Timer · \(minutes) min")
            startTitle = String(localized: "Start")
        case .running:
            timerTitleLabel.text = String(localized: "Timer · \(minutes) min")
            startTitle = String(localized: "Pause")
        case .paused:
            timerTitleLabel.text = String(localized: "Paused")
            startTitle = String(localized: "Resume")
        case .finished:
            timerTitleLabel.text = String(localized: "Time's up!")
            startTitle = String(localized: "Restart")
        }
        timerTitleLabel.textColor = timer.state == .finished ? .mbAccent : .mbTextSecondary
        timerStartButton.applyStyle(.primary, title: startTitle)
        timerResetButton.isEnabled = timer.state != .idle
    }

    private func updateTicker() {
        let anyRunning = timers.values.contains(where: \.isRunning)
        if anyRunning, ticker == nil {
            ticker = Timer.scheduledTimer(
                timeInterval: 1, target: self, selector: #selector(tick), userInfo: nil, repeats: true
            )
        } else if !anyRunning {
            stopTicker()
        }
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    @objc private func tick() {
        let now = Date()
        for number in timers.keys.sorted() {
            guard var timer = timers[number], timer.update(at: now) else { continue }
            timers[number] = timer
            timerFinished(stepNumber: number)
        }
        updateTicker()
        renderTimer()
    }

    /// Haptic + VoiceOver announcement, so the alert isn't only visual.
    private func timerFinished(stepNumber: Int) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UIAccessibility.post(
            notification: .announcement,
            argument: String(localized: "Time's up for step \(stepNumber)")
        )
    }
}
