import Foundation
import Observation

// Story progress for Trek Wrapped, driven by time rather than an animated width (like Instagram Stories):
// the current slide's `elapsed` grows with each frame while nothing pauses it, then the story advances.
@Observable
final class WrapStoryModel {
    static let slideDuration: TimeInterval = 4

    let count: Int
    private(set) var currentIndex = 0
    // Time shown of the current slide, 0…slideDuration
    private(set) var elapsed: TimeInterval = 0

    // Each reason to pause is kept apart so one ending doesn't resume another
    var isHolding = false { didSet { lastTick = nil } }
    var isInBackground = false { didSet { lastTick = nil } }
    var isButtonFocused = false { didSet { lastTick = nil } }

    // Frame time of the last tick; nil after a pause so the paused time isn't counted
    @ObservationIgnored private var lastTick: Date?

    init(count: Int) { self.count = max(count, 1) }

    var isLast: Bool { currentIndex == count - 1 }
    // The last slide's bar has filled and stays full
    var isFinished: Bool { isLast && elapsed >= Self.slideDuration }
    var isPaused: Bool { isHolding || isInBackground || isButtonFocused || isFinished }

    // Fill of segment i: done 1, current elapsed/duration, upcoming 0
    func fill(for i: Int) -> Double {
        if i < currentIndex { return 1 }
        if i > currentIndex { return 0 }
        return min(elapsed / Self.slideDuration, 1)
    }

    // One frame from the timeline: adds the frame's time, then advances when the slide is done
    func tick(_ date: Date) {
        guard !isPaused else { lastTick = nil; return }
        if let lastTick {
            // A long gap (e.g. a dropped frame burst) never skips more than a quarter second
            elapsed += min(max(date.timeIntervalSince(lastTick), 0), 0.25)
        }
        lastTick = date
        guard elapsed >= Self.slideDuration else { return }
        if isLast { elapsed = Self.slideDuration } else { show(currentIndex + 1) }
    }

    // Tap right: the current bar shows full at once and the next starts at 0 (nothing past the last slide)
    func next() {
        guard !isLast else { return }
        show(currentIndex + 1)
    }

    // Tap left: the previous slide restarts from 0; on the first slide only that slide restarts
    func previous() { show(max(currentIndex - 1, 0)) }

    // ✕ after a new trek: straight to the last slide
    func jumpToEnd() { show(count - 1) }

    private func show(_ index: Int) {
        currentIndex = min(max(index, 0), count - 1)
        elapsed = 0
        lastTick = nil
    }
}
