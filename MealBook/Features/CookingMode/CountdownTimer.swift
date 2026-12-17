import Foundation

/// A step timer. Pure value type: the current time is passed in, so it can be tested
/// without waiting, and it stays accurate even if the screen skips ticks.
struct CountdownTimer: Equatable {
    enum State: Equatable {
        case idle
        case running(endDate: Date)
        case paused(remaining: TimeInterval)
        case finished
    }

    let duration: TimeInterval
    private(set) var state: State = .idle

    init(duration: TimeInterval) {
        self.duration = duration
    }

    var isRunning: Bool {
        if case .running = state { true } else { false }
    }

    func remaining(at now: Date) -> TimeInterval {
        switch state {
        case .idle: duration
        case .running(let endDate): max(0, endDate.timeIntervalSince(now))
        case .paused(let remaining): remaining
        case .finished: 0
        }
    }

    /// Starts from the beginning or resumes after a pause. Does nothing while running.
    mutating func start(at now: Date) {
        switch state {
        case .idle, .finished: state = .running(endDate: now.addingTimeInterval(duration))
        case .paused(let remaining): state = .running(endDate: now.addingTimeInterval(remaining))
        case .running: break
        }
    }

    mutating func pause(at now: Date) {
        guard isRunning else { return }
        state = .paused(remaining: remaining(at: now))
    }

    mutating func reset() {
        state = .idle
    }

    /// Moves a running timer to `.finished` when time is up.
    /// - Returns: `true` only at the moment the timer finishes.
    mutating func update(at now: Date) -> Bool {
        guard isRunning, remaining(at: now) <= 0 else { return false }
        state = .finished
        return true
    }

    /// "25:00", "0:05", "1:05:00".
    static func format(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.up))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, secs)
            : String(format: "%d:%02d", minutes, secs)
    }
}
