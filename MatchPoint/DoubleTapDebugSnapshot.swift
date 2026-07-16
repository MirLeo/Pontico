import Foundation
import os

struct DoubleTapDebugSnapshot: Equatable {
    var isRunning: Bool = false
    var motionAvailable: Bool = true

    var accZ: Double = 0
    var gravityX: Double = 0
    var gravityY: Double = 0
    var gravityZ: Double = 0
    var gateAngleDeg: Double = 0
    var gateRawOpen: Bool = false
    var gateArmed: Bool = false
    var gateStreak: Int = 0

    var tapStateLabel: String = "idle"
    var lastProminenceG: Double?
    var lastRejectedProminenceG: Double?
    var pendingMinimum: Bool = false
    var inCooldown: Bool = false

    var singleTapCount: Int = 0
    var doubleTapCount: Int = 0
    var lastEvent: String = "—"

    static let empty = DoubleTapDebugSnapshot()
}

enum DoubleTapDebugLog {
    private static let logger = Logger(subsystem: "com.mirleo.MatchPoint", category: "DoubleTap")

    static func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    static func snapshot(_ s: DoubleTapDebugSnapshot) {
        logger.debug(
            """
            accZ=\(String(format: "%.3f", s.accZ), privacy: .public)g \
            angle=\(String(format: "%.1f", s.gateAngleDeg), privacy: .public)° \
            gate=\(s.gateArmed ? "ARM" : "off", privacy: .public) \
            streak=\(s.gateStreak, privacy: .public) \
            state=\(s.tapStateLabel, privacy: .public) \
            taps=\(s.singleTapCount, privacy: .public)/\(s.doubleTapCount, privacy: .public) \
            last=\(s.lastEvent, privacy: .public)
            """
        )
    }
}
