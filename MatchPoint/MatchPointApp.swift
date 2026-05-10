import SwiftUI

@main
struct MatchPointApp: App {
    @StateObject private var scoreModel = ScoreModel()

    var body: some Scene {
        WindowGroup {
            ScoreboardView(model: scoreModel)
        }
    }
}
