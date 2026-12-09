import SwiftUI
import WatchKit

@main
struct PonticoApp: App {
    @StateObject private var scoreModel = ScoreModel()

    var body: some Scene {
        WindowGroup {
            RootView(scoreModel: scoreModel)
        }
    }
}

private struct RootView: View {
    @ObservedObject var scoreModel: ScoreModel
    #if PONTICO_DOUBLE_TAP
    @StateObject private var doubleTapMotion = DoubleTapMotionService()
    #endif
    @StateObject private var pairing = PairSessionManager()
    @StateObject private var pairAccess = PairAccessStore()
    @Environment(\.scenePhase) private var scenePhase

    @State private var showOnboarding = false
    @State private var showWorkoutTip = false

    var body: some View {
        NavigationStack {
            ScoreboardView(model: scoreModel, pairing: pairing, pairAccess: pairAccess)
        }
        .onAppear {
            pairing.onHostedMatchBecameActive = { [pairAccess] in
                pairAccess.recordHostedMatchConnected()
            }
            #if PONTICO_DOUBLE_TAP
            wireDoubleTapScoring()
            syncDoubleTapMotion()
            #endif
            if !scoreModel.hasSeenOnboarding {
                showOnboarding = true
            } else if !scoreModel.hasSeenWorkoutTip {
                showWorkoutTip = true
            }
        }
        #if PONTICO_DOUBLE_TAP
        .onChange(of: scoreModel.inputMethod) { _, _ in
            syncDoubleTapMotion()
        }
        #endif
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background, .inactive:
                if scoreModel.hasMatchInProgress {
                    scoreModel.setWidgetMatchActive(true)
                }
            case .active:
                Task { await pairAccess.refresh() }
            @unknown default:
                break
            }
        }
        .onChange(of: scoreModel.onboardingReplayRequested) { _, requested in
            if requested { showOnboarding = true }
        }
        .onChange(of: scoreModel.workoutTipReplayRequested) { _, requested in
            if requested { showWorkoutTip = true }
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView {
                scoreModel.completeOnboarding()
                scoreModel.onboardingReplayRequested = false
                showOnboarding = false
                if !scoreModel.hasSeenWorkoutTip {
                    showWorkoutTip = true
                }
            }
        }
        .fullScreenCover(isPresented: $showWorkoutTip) {
            WorkoutInterruptionTipView {
                scoreModel.completeWorkoutTip()
                scoreModel.workoutTipReplayRequested = false
                showWorkoutTip = false
            }
        }
    }

    #if PONTICO_DOUBLE_TAP
    private func wireDoubleTapScoring() {
        doubleTapMotion.onDoubleTap = { [scoreModel, pairing] in
            guard scoreModel.inputMethod.usesMotionDoubleTap else { return }
            if pairing.isConnected {
                guard !pairing.engine.matchComplete else { return }
                pairing.scoreOwnSide()
            } else {
                switch scoreModel.profile {
                case .general:
                    break
                case .tennis:
                    if scoreModel.tennis.matchComplete { return }
                case .padel:
                    if scoreModel.padel.matchComplete { return }
                case .pickleball:
                    if scoreModel.pickleball.matchComplete { return }
                }
                scoreModel.pointHome()
            }
            WKInterfaceDevice.current().play(.success)
        }
    }

    private func syncDoubleTapMotion() {
        doubleTapMotion.setActive(
            scoreModel.inputMethod.usesMotionDoubleTap,
            detectorKind: scoreModel.inputMethod.motionDetectorKind ?? .heuristic
        )
    }
    #endif
}
