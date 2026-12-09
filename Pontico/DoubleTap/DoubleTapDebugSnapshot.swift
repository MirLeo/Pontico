#if PONTICO_DOUBLE_TAP
import Foundation
import os

enum DoubleTapDetectorKind: String, Equatable {
    case heuristic
    case cnn
}

struct DoubleTapDebugSnapshot: Equatable {
    var isRunning: Bool = false
    var motionAvailable: Bool = true
    var detectorKind: DoubleTapDetectorKind = .heuristic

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

    /// CNN-only: last tap probability from Core ML (0…1).
    var tapProbability: Float = 0
    /// CNN-only: consecutive hops above threshold.
    var consecutiveHits: Int = 0

    static let empty = DoubleTapDebugSnapshot()
}

enum DoubleTapDebugLog {
    private static let logger = Logger(subsystem: "com.mirleo.Pontico", category: "DoubleTap")

    static func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    static func snapshot(_ s: DoubleTapDebugSnapshot) {
        switch s.detectorKind {
        case .heuristic:
            logger.debug(
                """
                [heur] accZ=\(String(format: "%.3f", s.accZ), privacy: .public)g \
                angle=\(String(format: "%.1f", s.gateAngleDeg), privacy: .public)° \
                gate=\(s.gateArmed ? "ARM" : "off", privacy: .public) \
                streak=\(s.gateStreak, privacy: .public) \
                state=\(s.tapStateLabel, privacy: .public) \
                taps=\(s.singleTapCount, privacy: .public)/\(s.doubleTapCount, privacy: .public) \
                last=\(s.lastEvent, privacy: .public)
                """
            )
        case .cnn:
            logger.debug(
                """
                [ml] accZ=\(String(format: "%.3f", s.accZ), privacy: .public)g \
                angle=\(String(format: "%.1f", s.gateAngleDeg), privacy: .public)° \
                gate=\(s.gateArmed ? "OPEN" : "off", privacy: .public) \
                p=\(String(format: "%.2f", s.tapProbability), privacy: .public) \
                hits=\(s.consecutiveHits, privacy: .public) \
                taps=\(s.doubleTapCount, privacy: .public) \
                last=\(s.lastEvent, privacy: .public)
                """
            )
        }
    }
}
#endif
