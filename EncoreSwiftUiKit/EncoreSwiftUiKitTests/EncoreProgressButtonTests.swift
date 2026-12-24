@testable import EncoreSwiftUiKit
import SwiftUI
import XCTest

@MainActor
final class EncoreProgressButtonTests: XCTestCase {

    private var fireCount = 0

    private func makeTimer(duration: TimeInterval = 3) -> EncoreProgressTimer {
        fireCount = 0
        let timer = EncoreProgressTimer(duration: duration, usesLiveDriver: false)
        timer.onComplete = { [weak self] in
            self?.fireCount += 1
        }
        return timer
    }

    // MARK: - Progress

    func testStartsIdleAtZero() {
        let timer = makeTimer()
        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(timer.progress, 0, accuracy: 0.0001)
    }

    func testTickIgnoredWhileIdle() {
        let timer = makeTimer()
        timer.tick(elapsed: 1)
        XCTAssertEqual(timer.progress, 0, accuracy: 0.0001)
    }

    func testProgressAdvancesProportionally() {
        let timer = makeTimer(duration: 3)
        timer.start()
        timer.tick(elapsed: 1.5)
        XCTAssertEqual(timer.state, .running)
        XCTAssertEqual(timer.progress, 0.5, accuracy: 0.0001)
        timer.tick(elapsed: 0.75)
        XCTAssertEqual(timer.progress, 0.75, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 0)
    }

    func testCompletesAtDuration() {
        let timer = makeTimer(duration: 3)
        timer.start()
        for _ in 0 ..< 180 {
            timer.tick(elapsed: 1.0 / 60.0)
        }
        XCTAssertEqual(timer.state, .completed)
        XCTAssertEqual(timer.progress, 1, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 1)
    }

    func testOvershootClampsProgress() {
        let timer = makeTimer(duration: 3)
        timer.start()
        timer.tick(elapsed: 10)
        XCTAssertEqual(timer.progress, 1, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 1)
    }

    // MARK: - Fire once

    func testTimerEndThenTapFiresOnce() {
        let timer = makeTimer()
        timer.start()
        timer.tick(elapsed: 3)
        timer.fireNow()
        XCTAssertEqual(fireCount, 1)
    }

    func testTapThenTimerEndFiresOnce() {
        let timer = makeTimer()
        timer.start()
        timer.tick(elapsed: 1)
        timer.fireNow()
        timer.tick(elapsed: 5)
        XCTAssertEqual(fireCount, 1)
        XCTAssertEqual(timer.state, .completed)
    }

    func testDoubleFireNowFiresOnce() {
        let timer = makeTimer()
        timer.fireNow()
        timer.fireNow()
        XCTAssertEqual(fireCount, 1)
        XCTAssertTrue(timer.hasFired)
    }

    func testTapWhileIdleFires() {
        let timer = makeTimer()
        timer.fireNow()
        XCTAssertEqual(timer.state, .completed)
        XCTAssertEqual(timer.progress, 1, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 1)
    }

    // MARK: - Latest action

    func testReplacedOnCompleteIsCalledOnTimerEnd() {
        let timer = makeTimer(duration: 3)
        var newCount = 0
        timer.start()
        timer.tick(elapsed: 1)
        timer.onComplete = { newCount += 1 }
        timer.tick(elapsed: 2)
        timer.fireNow()
        XCTAssertEqual(fireCount, 0)
        XCTAssertEqual(newCount, 1)
    }

    func testReplacedOnCompleteIsCalledOnTapAndFiresOnce() {
        let timer = makeTimer(duration: 3)
        var newCount = 0
        timer.start()
        timer.tick(elapsed: 1)
        timer.onComplete = { newCount += 1 }
        XCTAssertEqual(timer.progress, 1.0 / 3.0, accuracy: 0.0001)
        timer.fireNow()
        timer.onComplete = { newCount += 10 }
        timer.fireNow()
        timer.tick(elapsed: 5)
        XCTAssertEqual(fireCount, 0)
        XCTAssertEqual(newCount, 1)
    }

    // MARK: - Pause / resume / reset

    func testPauseFreezesProgress() {
        let timer = makeTimer(duration: 3)
        timer.start()
        timer.tick(elapsed: 1.2)
        timer.pause()
        timer.tick(elapsed: 5)
        XCTAssertEqual(timer.state, .paused)
        XCTAssertEqual(timer.progress, 0.4, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 0)
    }

    func testResumeContinuesFromSamePoint() {
        let timer = makeTimer(duration: 3)
        timer.start()
        timer.tick(elapsed: 1.2)
        timer.pause()
        timer.resume()
        timer.tick(elapsed: 0.3)
        XCTAssertEqual(timer.progress, 0.5, accuracy: 0.0001)
        timer.tick(elapsed: 1.5)
        XCTAssertEqual(fireCount, 1)
    }

    func testResetReturnsToIdleAndRearms() {
        let timer = makeTimer()
        timer.start()
        timer.tick(elapsed: 3)
        XCTAssertEqual(fireCount, 1)
        timer.reset()
        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(timer.progress, 0, accuracy: 0.0001)
        XCTAssertFalse(timer.hasFired)
        timer.start()
        timer.tick(elapsed: 3)
        XCTAssertEqual(fireCount, 2)
    }

    // MARK: - Duration edge cases

    func testZeroDurationFiresImmediatelyOnStart() {
        let timer = makeTimer(duration: 0)
        timer.start()
        XCTAssertEqual(timer.state, .completed)
        XCTAssertEqual(timer.progress, 1, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 1)
    }

    func testNegativeDurationFiresImmediatelyOnStart() {
        let timer = makeTimer(duration: -2)
        timer.start()
        XCTAssertEqual(timer.state, .completed)
        XCTAssertEqual(fireCount, 1)
    }

    // MARK: - View conditions (loading / disabled / VoiceOver / background)

    func testApplyDefaultConditionsStarts() {
        let timer = makeTimer()
        timer.apply(.init())
        XCTAssertEqual(timer.state, .running)
    }

    func testLoadingDoesNotRunOrFire() {
        let timer = makeTimer()
        timer.apply(.init(isLoading: true))
        timer.tick(elapsed: 10)
        timer.fireNow()
        XCTAssertEqual(timer.state, .loading)
        XCTAssertEqual(fireCount, 0)
    }

    func testLoadingEndsThenStarts() {
        let timer = makeTimer()
        timer.apply(.init(isLoading: true))
        timer.apply(.init(isLoading: false))
        XCTAssertEqual(timer.state, .running)
    }

    func testDisabledDoesNotRunOrFire() {
        let timer = makeTimer()
        timer.apply(.init(isEnabled: false))
        timer.tick(elapsed: 10)
        timer.fireNow()
        XCTAssertEqual(timer.state, .disabled)
        XCTAssertEqual(fireCount, 0)
    }

    func testDisabledMidRunKeepsProgressAndResumes() {
        let timer = makeTimer(duration: 3)
        timer.apply(.init())
        timer.tick(elapsed: 1.5)
        timer.apply(.init(isEnabled: false))
        timer.tick(elapsed: 5)
        XCTAssertEqual(timer.progress, 0.5, accuracy: 0.0001)
        timer.apply(.init())
        XCTAssertEqual(timer.state, .running)
        timer.tick(elapsed: 1.5)
        XCTAssertEqual(fireCount, 1)
    }

    func testVoiceOverDoesNotAutoFireButTapStillFires() {
        let timer = makeTimer()
        timer.apply(.init(isVoiceOverRunning: true))
        timer.tick(elapsed: 10)
        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(fireCount, 0)
        timer.fireNow()
        XCTAssertEqual(fireCount, 1)
    }

    func testVoiceOverTurningOnPausesRunningTimer() {
        let timer = makeTimer(duration: 3)
        timer.apply(.init())
        timer.tick(elapsed: 1)
        timer.apply(.init(isVoiceOverRunning: true))
        XCTAssertEqual(timer.state, .paused)
    }

    func testHostPauseAndAppBackgroundPause() {
        let timer = makeTimer(duration: 3)
        timer.apply(.init())
        timer.tick(elapsed: 1)
        timer.apply(.init(isPaused: true))
        XCTAssertEqual(timer.state, .paused)
        timer.apply(.init())
        XCTAssertEqual(timer.state, .running)
        timer.apply(.init(isAppActive: false))
        XCTAssertEqual(timer.state, .paused)
        timer.tick(elapsed: 5)
        XCTAssertEqual(fireCount, 0)
    }

    func testAppInactiveOnAppearNeverAutoFires() {
        let timer = makeTimer(duration: 3)
        timer.apply(.init(isAppActive: false))
        timer.tick(elapsed: 10)
        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(timer.progress, 0, accuracy: 0.0001)
        XCTAssertEqual(fireCount, 0)
        timer.apply(.init())
        XCTAssertEqual(timer.state, .running)
    }

    func testAutoStartFalseStaysIdle() {
        let timer = makeTimer()
        timer.apply(.init(autoStart: false))
        timer.tick(elapsed: 10)
        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(fireCount, 0)
    }

    func testCompletedIgnoresLaterConditions() {
        let timer = makeTimer()
        timer.fireNow()
        timer.apply(.init(isLoading: true))
        XCTAssertEqual(timer.state, .completed)
    }

    func testFreezeForPreviews() {
        let timer = makeTimer()
        timer.freeze(progress: 0.4, state: .paused)
        XCTAssertEqual(timer.progress, 0.4, accuracy: 0.0001)
        XCTAssertEqual(timer.state, .paused)
        XCTAssertEqual(fireCount, 0)
    }
}
